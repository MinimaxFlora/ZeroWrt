# AI 快速上手（5 分钟）

> 这份文档的目标：让一个没有任何上下文的 AI/新人，读完就能安全地改这个仓库。
> 只写事实和约束，不写愿景。

## 1. 这是什么

**ZeroWrt** = 一套在 `openwrt/openwrt` **v25.12.x** 之上构建 **x86_64** 固件的脚本集合。
结构照抄 [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)，但目标平台是
**x86/64、内核 6.12、clang 编内核**。

两个仓库配套：

| 仓库 | 作用 |
| --- | --- |
| `MinimaxFlora/ZeroWrt` | 构建脚本 + 补丁 + `.config` 片段（默认分支 **`openwrt-25.12`**） |
| `MinimaxFlora/openwrt_caches` | 预编译工具链（tag **`openwrt-25.12`**，分支 `main`） |

## 2. 构建链路（唯一正确顺序）

```
① 改代码 → 推 ZeroWrt(openwrt-25.12)
② 触发 openwrt_caches 的 gcc14/15/16（3 个，各含 noccache/ccache 两个 job）
③ 三个都 success → 触发 ZeroWrt 的 Build release（gcc16）
```

**② 必须在 ③ 之前完成**。固件构建会下 `toolchain_musl_x86_64_gcc-16.tar.zst` 并解压成
`build_dir/ dl/ staging_dir/ tmp/`，缓存和脚本不同源会得到不可预期的行为。

`build.sh` 实际做的事（顺序很重要）：

```
拉脚本(00/01/02/05/10) → git clone openwrt(v25.12.x) → 写 feeds.conf(带 pin) →
feeds update/install → 拼 .config → 【BUILD_FAST】下载解压工具链缓存 →
跑 00/01/02/05/10 → 解 key2.tar.gz(apk 密钥) → CONFIG_SIGNED_PACKAGES=y →
make defconfig → 校验 gcc 版本真的生效 → make -j world → 生成 ota-meta.json
```

## 3. 目录速查

```
build.sh                    软链接 -> zerowrt/build.sh
zerowrt/build.sh            主脚本（~700 行），所有环境变量在这里解析
zerowrt/scripts/00..10      构建阶段脚本，按编号顺序执行
zerowrt/patch/generic-25.12/  15 个 OpenWrt 树补丁（UPX/LTO/mold/gcc16/clang…）
zerowrt/patch/kernel-6.12/    bbr3(20) / lrng(30) / btf(2)，给 linux 6.12
zerowrt/patch/clang/          linux-atm / macremapper / netatop
zerowrt/patch/luci/           8 个 LuCI 界面补丁(重启弹窗/内存/存储/dmesg 颜色…)
zerowrt/patch/firewall4/      fullcone / bcm-fullcone / flow-offload / 自定义 nft 命令
zerowrt/patch/sqm-scripts/    r4s 的 sqm-scripts Makefile（去掉 iptables 依赖）
zerowrt/patch/key2.tar.gz     apk 签名私钥（公开的，见 SECURITY.md）
zerowrt/patch/packages-patches_gcc16/  elfutils / libwebsockets
zerowrt/25-config-common     所有设备共用的 .config
zerowrt/25-config-musl-x86   x86_64 专属 .config
zerowrt/generic/config-*     bpf / lto / mold / dpdk / glibc 片段 + upx_list.txt
.github/workflows/build-release.yml   固件构建
docs/                        本目录
```

## 4. 硬约束（违反就会炸，都是有代价换来的）

### 4.1 内核配置不能重复赋值

- `.config` 里的 `CONFIG_KERNEL_<X>` 会被 OpenWrt 用 awk 转成内核 `.config.target` 里的 `CONFIG_<X>`
- `generic-25.12/0006` 补丁给 `include/kernel-defaults.mk` 加了 `Kernel/Configure` hook，
  会往 `.config.set` 追加 `CONFIG_LRNG*` / BTF 选项
- **同一个符号出现两次 → kconfig `Restart config` → 交互提问 → CI 无 stdin → `syncconfig Error 1`**

兜底是 `01-prepare_base-mainline.sh` 往 `Kernel/CompileModules/Default` 和
`Kernel/CompileImage/Default` 开头插的一行：

```make
$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true
```

它把 `.config` 按默认值补全，syncconfig 就没有"新符号"可问。
**不要删这一行**，删了内核配置阶段会重新变成交互式。

### 4.2 不要用 `CCACHE` 当环境变量名

工作流里曾用 `CCACHE: 'false'`，被 `make` 继承后，`sqlite3`（用 autosetup）把它当成
ccache 命令，编译命令变成 `false x86_64-...-gcc`，configure 直接判定"编译器不可用"。
现在叫 `CCACHE_ENABLED`，并且在调用 `build.sh` 前 `unset CCACHE`。

### 4.3 `IGNORE_ERRORS="n m"` 会吞掉包失败

主构建是 `make -j$cores IGNORE_ERRORS="n m"`，所以普通包失败只打印一行
`ERROR: package/xxx failed to build.` 就继续。**但依赖包失败会让 `package/compile` 整体中断**
（例如 `elfutils` 是别人的依赖，它挂了整个构建就退出）。

构建脚本末尾会自动做两件事：

1. `dump_package_logs`：把 `logs/package/**` 里含 error 的日志尾部打出来
2. `diag_failed_pkgs_from_log`：从构建日志里 grep 失败包，逐个 `make <pkg>/compile V=s | tail -30`

所以**任何包失败，真实报错都会出现在 CI 日志里**，不要靠猜。

### 4.4 `@BROKEN` 只能用 sed 加在单行 `DEPENDS` 上

`sed 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/'` 对**多行 DEPENDS**（行尾有 `\`）
会破坏 Makefile，报 `recipe commences before first target`。jool 就是这么被搞坏的。

### 4.5 补丁目录与应用顺序

OpenWrt 按 `backport-<ver>` → `pending-<ver>` → `hack-<ver>` 应用。
LRNG 里有回退 OpenWrt backport 的补丁（`0026~0029`），所以只能在 `hack-6.12`。

## 5. 常见失败 → 结论（详见 troubleshooting.md）

| 现象 | 结论 |
| --- | --- |
| `KMSAN ... (NEW)` / `LTO_CLANG_THIN (NEW)` / `LRNG_AIS2031...(NEW)` + `Restart config` | 内核配置重复赋值，靠 olddefconfig hook 兜底；不要手动往 `config-6.12` 再写一遍 LRNG |
| `sqlite3` : `C compiler...false ...` / `Checking for stdlib.h...not found` | 环境变量 `CCACHE` 泄漏，见 4.2 |
| `elfutils` 失败 | 缺 gcc16 的 `900-fix-gcc16-null-dereference-with-lto.patch`（在 `05` 里） |
| `xtables-addons`: `No rule to make target '../mconfig'` | sbwml 的 fork 跳过了 `Makefile.extra`，`XA_ABSTOPSRCDIR` 为空；用 `MinimaxFlora/kmod_packages_net_xtables-addons@openwrt-25.12`（补丁 0008 已修：`include $(src)/../mconfig`） |
| `xtables-addons`/`coova-chilli`/`dmx_usb_module` 在 clang 下编不过 | 换 sbwml 的 fork（`05` 的 clang 段） |
| `rtl8812au-ct`/`rtl8852au`/`rtl8822cs` 失败 | clang 不兼容，`05` 里标 `@BROKEN` |
| `No rule to make target 'package/feeds/...'` | feeds 没装（`feeds install -a` 失败），不是代码问题 |
| 镜像名是 `openwrt-25.12.6-*` | workflow 的 Prepare 步骤会改名成 `zerowrt-*`，没改名说明那步没跑 |
| `Node.js 20 is deprecated` | action 版本旧了，`.github/dependabot.yml` 每周自动提 PR |

## 6. 改代码时的最小验证

```bash
bash -n zerowrt/build.sh
bash -n zerowrt/scripts/*.sh
python3 -c "import yaml;yaml.safe_load(open('.github/workflows/build-release.yml'))"
```

只验证配置、不编译：

```bash
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64
```

## 7. 安全注意

`zerowrt/patch/key2.tar.gz` 里有**公开的 apk 签名私钥**。它让 `apk` 信任本固件的包，
但因为私钥公开，任何人也都能签。分发固件前请读 [`../SECURITY.md`](../SECURITY.md)。
