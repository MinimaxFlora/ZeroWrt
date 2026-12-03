# 排错手册

这里的每一条都是实际踩过的，附了日志特征和结论。遇到新问题请补进来。

---

## 1. kconfig `Restart config`

### 现象

```
.config:9539:warning: override: reassigning to symbol LRNG
*
* Restart config...
*
KMSAN: detector of uninitialized values use (KMSAN) [N/y/?] (NEW)
make[8]: *** [scripts/kconfig/Makefile:85: syncconfig] Error 1
make[6]: *** [.../Makefile:797: include/config/auto.conf.cmd] Error 2
    ERROR: target/linux failed to build.
```

也可能停在别的符号上：`LTO_CLANG_THIN (NEW)`、`LRNG_AIS2031_NTG1_SEEDING_STRATEGY (NEW)`。

### 原因

内核 `.config` 里有**重复赋值**。最常见的来源：

- `CONFIG_KERNEL_LRNG=y` 经 OpenWrt 的 awk 变成 `CONFIG_LRNG=y`，而
  `generic-25.12/0006` 的 hook 又追加一遍 `CONFIG_LRNG=y`
- `CONFIG_LRNG`、`CONFIG_RANDOM_DEFAULT_IMPL` 是 LRNG 补丁里的 **choice** 符号，
  choice 重复赋值会直接触发 restart

一旦 restart，kconfig 就对**所有没赋值的符号**开口提问；CI 没有 stdin，问到第一个
`(NEW)` 就 EOF → `Error 1`。

### 结论 / 修法

**不要删** `01-prepare_base-mainline.sh` 里的这段（插在
`Kernel/CompileModules/Default` 和 `Kernel/CompileImage/Default` 开头）：

```make
$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true
```

它把 `.config` 按默认值补全，restart 之后没有新符号可问，最多留 warning。

`build.sh` 的 make 还包了 `yes "" | make ...` 作为第二道保险。

> 历史上试过的错路：往 `target/linux/generic/config-6.12` 手写 `CONFIG_LRNG*`（会和 hook
> 冲突）、裁掉 0006 的 BTF/LRNG 段（LRNG 子选项没人写，又换别的符号报错）、只删整个 hunk
> （LTO choice 没有选中项）。最终就是"用他的原版 0006 + olddefconfig 兜底"。

---

## 2. `sqlite3` 失败：`C compiler...false`

### 现象

```
Configuring SQLite version 3.53.1
C compiler...false x86_64-openwrt-linux-musl-gcc -O2 -mtune=generic ... -flto=jobserver ...
Build C compiler...cc
Checking for stdlib.h...not found
Error: Compiler does not work. See config.log
```

### 原因

sqlite 3.53 用 **autosetup**，`autosetup/cc.tcl` 打印的是：

```tcl
msg-result "C compiler...[get-define CCACHE] [get-define CC] [get-define CFLAGS] ..."
```

那个 `false` 是 **`CCACHE` 的值**，不是 `CC`。工作流 job env 里写过
`CCACHE: ${{ github.event.inputs.ccache || 'false' }}`，被 `bash build.sh` → `make`
继承成 make 变量，autosetup 就把 `CCACHE` 定义成 `false`，编译命令变成
`false x86_64-...-gcc ...`，必然失败。只有 sqlite3 挂，因为只有它读 `CCACHE`。

### 修法

工作流里改名 `CCACHE_ENABLED`，并在调用 `build.sh` 前 `unset CCACHE`。
**不要**再用 `CCACHE` 当环境变量名。

---

## 3. `elfutils` 失败（gcc16）

### 现象

```
ERROR: package/libs/elfutils failed to build.
```

### 原因

gcc16 + LTO 下 elfutils 有空指针解引用问题，需要
`package/libs/elfutils/patches/900-fix-gcc16-null-dereference-with-lto.patch`。
`05-fix-source.sh` 的 gcc16 段负责放这个补丁；如果那段被删/没生效就会失败。

同类还有 `libwebsockets`（`900-fix-build-for-gcc-16.patch`）和 `bash`
（`PKG_BUILD_FLAGS:=no-lto`）。

### 修法

确认 `05-fix-source.sh` 里这段存在且 `USE_GCC16=y`：

```bash
if [ "$USE_GCC16" = "y" ]; then
    curl -fsS "$mirror/zerowrt/patch/packages-patches_gcc16/elfutils/900-fix-gcc16-null-dereference-with-lto.patch" \
        > package/libs/elfutils/patches/900-fix-gcc16-null-dereference-with-lto.patch
    ...
fi
```

---

## 4. `xtables-addons`：`No rule to make target '../mconfig'`

### 现象

```
make[5]: *** No rule to make target '../mconfig'.  Stop.
make[4]: *** [.../linux-6.12.112/Makefile:1967: .../xtables-addons-3.27/extensions] Error 2
```

### 原因（完整链条）

`mconfig` **不是** configure 生成的，它是 tarball 里自带的文件（377 字节）。问题是
`extensions/Kbuild` 第一行：

```make
include ${XA_ABSTOPSRCDIR}/mconfig
```

`XA_ABSTOPSRCDIR` 来自 `Makefile.extra`：

```make
# Makefile.extra:8,11
XA_ABSTOPSRCDIR = ${abs_top_srcdir}
export XA_ABSTOPSRCDIR
```

上游的构建流程是：`configure` 生成顶层 `Makefile` → 顶层 `Makefile` include
`Makefile.extra` → 变量被赋值并 **export** → 顶层 make 再调 kbuild，子进程继承环境变量。

而 sbwml 的 fork 把中间那层删了，直接调 kbuild：

```make
define Build/Compile
	$(KERNEL_MAKE) $(PKG_JOBS) -C $(LINUX_DIR) $(KERNEL_MAKE_FLAGS) \
		M="$(PKG_BUILD_DIR)/extensions" modules
endef
```

`Makefile.extra` 永远不被读 → 变量为空 → `include /mconfig` → GNU make 会尝试
"重造"这个 included 文件 → 报 `No rule to make target '../mconfig'`。

### 修法

**用我们自己的 fork**：<https://github.com/MinimaxFlora/kmod_packages_net_xtables-addons>
的 `openwrt-25.12` 分支（= xtables-addons 3.27 + 8 个补丁），其中
`patches/0008-fix-include-mconfig-path.patch` 把那行改成：

```diff
-include ${XA_ABSTOPSRCDIR}/mconfig
+include $(src)/../mconfig
```

**注意 `$(src)` 不能省**：GNU make 的 `include` 是相对 **当前工作目录** 解析的，
而 kbuild 的 CWD 是内核目录（`LINUX_DIR`），所以写 `include ../mconfig` 会解析成
内核目录的上一级，报**一模一样**的 `No rule to make target '../mconfig'`。
`$(src)` 由 kbuild 注入（= 模块目录绝对路径），这样才指向包自己的 `mconfig`。

`05-fix-source.sh` 里就是普通的 `rm -rf` + `git clone -b openwrt-25.12 <我们的仓库>`，
不需要额外 sed / 环境变量。8 个补丁对 3.27 源码实测全部可应用。

> 注：sbwml 的构建里同样会打印这行 ERROR，只是 `xtables-addons` 是 `=m` 不进镜像，
> 又被 `IGNORE_ERRORS="n m"` 吞掉，所以整体仍然 `Build success` —— 属于静默失败。

---

## 5. clang 内核下的一批 kmod 编不过

| 包 | 日志特征 | 处理 |
| --- | --- | --- |
| `xtables-addons` | 同第 4 条 | 换 sbwml fork + configure |
| `coova-chilli` | 模块源码 clang 报错 | 换 `sbwml/kmod_packages_net_coova-chilli` |
| `dmx_usb_module` | 同上 | 换 `git.cooluc.com/sbwml/feeds_packages_libs_dmx_usb_module` |
| `netatop` | `-Wstrict-prototypes` | `sed $(MAKE)→$(KERNEL_MAKE)` + `900-fix-build-with-clang.patch` |
| `macremapper` | 模块 Makefile 没带 `CC`/`LD` | `100-macremapper-fix-clang-build.patch` |
| `linux-atm` | include 顺序 | `openwrt-fix-build-with-clang.patch` |
| `rtl8812au-ct` / `rtl8852au` / `rtl8822cs` | Realtek 驱动不兼容 | 标 `@BROKEN`（只影响 clang 构建） |
| `jool` | 6.12 + clang 编不过 | `25-config-common` 里 `is not set` |

**`@BROKEN` 的正确写法**：只能用在**单行** `DEPENDS` 上：

```bash
sed -i 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/' Makefile
```

对多行 `DEPENDS`（行尾有 `\`）会破坏 Makefile，报
`Makefile:148: *** recipe commences before first target.  Stop.`（jool 就这么被搞坏过）。

---

## 6. `IGNORE_ERRORS` 到底会不会中断构建

主构建：`make -j$cores IGNORE_ERRORS="n m"`。

- 普通包失败 → 只打印 `ERROR: package/xxx failed to build.`，**构建继续**
- 但**依赖包**失败（例如 `elfutils` 是别人的依赖）→ `package/compile` 整体失败，
  构建以 `world Error 1` 结束

不管哪种，脚本现在都会把失败原因打出来：

```
===== verbose retry: <pkg> =====
（V=s 复编的尾部 30 行）
```

---

## 7. `No rule to make target 'package/feeds/packages/xxx'`

feeds 没装。检查 `build.sh` 里 `./scripts/feeds update -a` / `install -a` 是否失败
（网络问题最常见）。不是代码问题。

---

## 8. 镜像名是 `openwrt-25.12.6-*` 而不是 `zerowrt-*`

workflow 的 `Prepare firmware files` 负责改名：

```bash
n=$(basename "$f" | sed -E 's/^openwrt-[0-9][0-9.]*-//')
cp -a "$f" "rom/zerowrt-$n"
```

没改名说明那一步没跑（`if: steps.compile.outcome == 'success'` 不满足，即编译失败）。

---

## 9. `Node.js 20 is deprecated`

action 版本旧了。已经升级到 `checkout@v7` / `upload-artifact@v7` / `cache@v6` /
`release-action@v1.21.0`，并加了 `.github/dependabot.yml` 每周自动提 PR。

---

## 10. 构建时长参考

| 场景 | 时间 |
| --- | --- |
| 工具链缓存构建（`BUILD_TOOLCHAIN=y`） | 40-60 分钟 |
| 固件构建（缓存命中 + clang 内核 + `ALL_KMODS`） | 约 3 小时 |
| 固件构建（无缓存，从源码编工具链） | 3.5-4 小时 |

`KERNEL_CLANG_LTO=y` + `ALL_KMODS`（~966 个 kmod）= 慢的主要来源，属正常。

## 11. 状态 → 防火墙 里多出「IPtables 防火墙」这个 tab

### 现象

`状态 → 防火墙` 顶部出现 `NFTables 防火墙` 和 `IPtables 防火墙` 两个 tab；
r4s 的固件只有一个。

### 原因

tab 由 `luci-mod-status` 的菜单项决定：

```json
"admin/status/firewall/iptables": { "depends": { "fs": { "/usr/sbin/iptables": "executable" } } }
```

只要镜像里有 `/usr/sbin/iptables` 就会显示。而 `sqm-scripts`（feeds 原版）依赖
`+iptables +iptables-mod-ipopt`，会把 `iptables-nft` 拉进镜像。

### 修法

用 r4s 的 `sqm-scripts` Makefile（`zerowrt/patch/sqm-scripts/Makefile`，`02` 里覆盖）：

```diff
-  DEPENDS:=+tc +ip +kmod-sched-cake +kmod-ifb +iptables +iptables-mod-ipopt
+  DEPENDS:=+tc +kmod-sched-cake +kmod-ifb
```

镜像里没有 iptables 二进制，tab 自然消失，SQM 功能不受影响。

---

## N. OTA 一直显示「已是最新版本」

### 现象

索引里明明有新构建，`ota check` 返回 `newer: false`，`matched_key` 指向一条旧记录。

### 原因

索引里同一个设备存在多个键（例如 `x86_64+efi` 与 `generic+efi`）。旧版 `/usr/bin/ota`
在候选键里**取第一个命中的**就停，于是读到了旧构建的那条（URL 往往已经 404）。

### 结论 / 修法

`luci-app-ota` 已改为在所有候选键里取 **build_date 最大** 的那条（1.0.0-r3）。确认方式：

```sh
ota check | grep -E 'matched_key|newer'
```

同时站点侧（`Zerowrt-Website/tools/gen_site_data.py`）会丢弃"该 release 里没有对应文件"
的旧条目，避免 404 链接继续留在索引里。

---

## N+1. kmods 源 404 / `apk add` 找不到包

| 检查 | 命令 |
| --- | --- |
| 站点上有没有这个内核目录 | `curl -sI https://kmod.tatalvpai.vip/25.12/targets/x86/64/<dir>/packages.adb` |
| 固件里的 kernel 版本 | `grep '^kernel=' /etc/apk/world` |
| 两者是否一致 | 目录名必须等于 `<内核版本>~<vermagic>-r1` |

不一致的典型原因：换了内核但还在用旧固件；或者 `openwrt_core` 同步还没跑（构建结束后约 3 分钟）。

---

## N+2. `repository_dispatch` 好像没触发

API 立刻返回 `204`，但工作流列表里要 **约 3 分钟**后才有运行。实测时间线：

```
t=0       dispatch -> HTTP 204
t=32…161s 列表里没有新运行
t=194s    出现 run（event=repository_dispatch），随后成功
```

等够时间再看，不要加 `sleep 20` 之类的兜底轮询，那只会造成重复运行。
