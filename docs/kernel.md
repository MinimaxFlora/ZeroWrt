# 内核：BBRv3 / LRNG / BTF 与 clang 内核

目标内核：**linux 6.12**（`KERNEL_PATCHVER:=6.12`，当前 tag 是 6.12.112）。

## 补丁清单

| 目录 | 数量 | 落盘位置 | 内容 |
| --- | --- | --- | --- |
| `patch/kernel-6.12/bbr3/` | 20 | `target/linux/generic/backport-6.12/010-bbr3-*` | TCP BBRv3（含 `tcp_bbr.c` 原地升级、`TCP_CONG_WANTS_CE_EVENT`、x86 CFI/BPF 适配） |
| `patch/kernel-6.12/lrng/` | 30 | `target/linux/generic/hack-6.12/011-LRNG-*` | Linux Random Number Generator（新随机数实现） |
| `patch/kernel-6.12/btf/` | 2 | `target/linux/generic/hack-6.12/99x-*` | 静默 BTF 模块警告、跳过 `struct module` 尺寸校验 |

三组**默认无条件应用**（和 r4s 一致，没有开关）。`ENABLE_LRNG` 只负责写
`CONFIG_KERNEL_LRNG=y` 并关掉 `urandom-seed`/`urngd`。

## 为什么 LRNG 必须在 `hack-6.12`

OpenWrt 的应用顺序是 `backport-<ver>` → `pending-<ver>` → `hack-<ver>`。
LRNG 里的 `0026~0029` 是 **undo/revert** 补丁，要回退 OpenWrt 自带的 backport，
只有放在最后一步（`hack`）才成立。

另外 6.12 这套**必须带 `011-LRNG-0000`**（scheduler backport）：

```
$ patch -p1 < 011-LRNG-0012-...   # 去掉 0000 时
Hunk #1 FAILED at 9.
```

所以清单比 r4s 的 6.18 版（`0001~0025`）多 `0000` 和 `0026~0029`。

## LRNG 的配置是怎么生效的

`generic-25.12/0006-build-kernel-add-out-of-tree-kernel-config.patch` 做了三件事：

1. `config/Config-devel.in` 加 `config KERNEL_LRNG`
2. `include/kernel-defaults.mk` 的 `Kernel/Configure` 里加 `# CLANG` 段（clang 时写 LTO/RANDSTRUCT）
3. 同一处加 `# BTF` 段和 `# LRNG` 段：`CONFIG_KERNEL_LRNG=y` 时把整组
   `CONFIG_LRNG*` 追加到内核 `.config.set`

所以 `build.sh` 只要写 `CONFIG_KERNEL_LRNG=y`，其余由 hook 负责——这就是 r4s 的做法。

### 重复赋值的坑

`.config` 里的 `CONFIG_KERNEL_LRNG=y` 会被 OpenWrt 的 awk 转成 `.config.target` 里的
`CONFIG_LRNG=y`，hook 又追加一遍 → kconfig 认为配置被改过：

```
.config:9539:warning: override: reassigning to symbol LRNG
* Restart config...
KMSAN ... (NEW) make[8]: *** [scripts/kconfig/Makefile:85: syncconfig] Error 1
```

`CONFIG_LRNG` / `CONFIG_RANDOM_DEFAULT_IMPL` 是 LRNG 补丁里的 **choice** 符号，
重复赋值最容易触发这个。

**兜底**：`01` 往 `Kernel/CompileModules/Default` 和 `Kernel/CompileImage/Default` 开头插了

```make
$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true
```

它按默认值把所有符号写进 `.config`，之后的 `syncconfig` 没有"新符号"可问，最多只留 warning。
`build.sh` 的 make 还包了一层 `yes "" | make ...` 作为第二道保险。

## clang 内核（`KERNEL_CLANG_LTO=y`）

`generic-25.12/0005-kernel-Add-support-for-llvm-clang-compiler.patch` 提供：

- `config KERNEL_CC`（字符串，DEVEL 下可见）
- `KERNEL_CC` 含 `clang` 时给 kbuild 追加 `LD="ld.lld" LLVM=1 LLVM_IAS=1`
- `include/package.mk` 里 `MAKE := $(KERNEL_MAKE)`

最后一条会让**包构建**也用内核的 make 变量，所以有几个包需要单独修：

| 包 | 问题 | 处理（`05` 的 clang 段） |
| --- | --- | --- |
| `linux-atm` | `kernel.mk` 在 `package.mk` 之前 include，顺序反了编不过 | 打 `patch/clang/linux-atm/...` 把 include 挪后 |
| `macremapper` | 模块 Makefile 不带 clang 的 `CC`/`LD` | `patch/clang/macremapper/...` |
| `netatop` | 用 `$(MAKE)`；模块 `-Wstrict-prototypes` 报错 | `sed MAKE→KERNEL_MAKE` + `patch/clang/netatop/...` |
| `xtables-addons` | fork 跳过了 `Makefile.extra`，`XA_ABSTOPSRCDIR` 为空 | 用 `MinimaxFlora/kmod_packages_net_xtables-addons@openwrt-25.12`（补丁 0008 换成 `include $(src)/../mconfig`） |
| `coova-chilli` / `dmx_usb_module` | 同上 | 换 sbwml 的 fork |
| `rtl8812au-ct` / `rtl8852au` / `rtl8822cs` | Realtek 驱动不兼容 | 标 `@BROKEN` |

其它 clang 相关的 `.config` 要求：

```
CONFIG_EXTRA_OPTIMIZATION=""
# CONFIG_PACKAGE_kselftests-bpf is not set
```

### jool（NAT64 / SIIT）

`25-config-common` 里不需要写 jool：生成的 Kconfig 是

```
config PACKAGE_kmod-jool-netfilter
	default m if ALL||ALL_NONSHARED||ALL_KMODS
config PACKAGE_jool-tools-netfilter
	default m if ALL||ALL_NONSHARED
```

所以 `25-config-musl-x86` 里的 `CONFIG_ALL_KMODS=y` / `CONFIG_ALL_NONSHARED=y` 已经把它
选成 `=m`：编出来进 kmods / 插件源，但不进固件，需要时
`apk add kmod-jool-netfilter jool-tools-netfilter`。要在镜像里开箱即用再显式写 `=y`。

上游 `net/jool` 是 4.1.15，自带 `100-fix-compilation-warning-simple-fix.patch`
（`PTR_AS_UINT_TYPE` → `uintptr_t`），源码里也按内核版本切了
`flowi4_dscp`/`flowi4_tos` 和 `timer_delete_sync`/`del_timer_sync`，6.12 不需要再补。

还需要一个 `05` 里打的包级补丁 `patch/jool/0001-jool-Makefile-modpost-see-common-symvers.patch`：
jool 的 `Build/Compile` 把 common / nat64 / siit 分成三次 `make M=` 编，nat64 和 siit 引用
common 导出的 `jool_nat64_get` 等符号，但每次都只读内核的 `Module.symvers`，modpost 于是报
`jool_nat64_get ... undefined!` 直接失败。补丁把 common 的 `Module.symvers` 通过
`KBUILD_EXTRA_SYMBOLS` 传进去，并按 sbwml 的写法加 `KBUILD_MODPOST_WARN=1` 兜底。

**不要**照抄 sbwml 的 `900-fix-build-with-linux-6.18.patch`：它把 `flowi4_dscp` /
`timer_delete_sync` 那两处直接写成 6.18 的新 API，套到 6.12 上符号不存在，反而编不过。

## gcc16

`generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch` 引入 gcc 16.1.0 +
`toolchain/gcc/patches-16.x/*`。配套的包修补在 `05` 的 gcc16 段：

| 目标 | 修补 |
| --- | --- |
| `package/libs/elfutils` | `900-fix-gcc16-null-dereference-with-lto.patch` |
| `feeds/packages/libs/libwebsockets` | `900-fix-build-for-gcc-16.patch` |
| `feeds/packages/utils/bash` | `PKG_BUILD_FLAGS:=no-lto` |
| `feeds/packages/net/xl2tpd` | `TARGET_CFLAGS += -std=gnu17` |

`build.sh` 在 `make defconfig` 之后会校验 `CONFIG_GCC_USE_VERSION_16=y`，
不生效直接退出（防止"以为编了 gcc16 其实还是默认"）。

## 验证补丁能否应用

```bash
# 下载对应内核源码
curl -LO https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.12.112.tar.xz
tar -xf linux-6.12.112.tar.xz -C /tmp
cd /tmp/linux-6.12.112
for p in /path/to/ZeroWrt/zerowrt/patch/kernel-6.12/bbr3/*.patch; do
  patch -p1 --forward < "$p" || echo "FAIL $p"
done
```

本文档记录的验证结果：bbr3 **20/20**、lrng **30/30** 可应用（仅 offset，
`011-LRNG-0022` 有一处 fuzz 1）。

## vermagic 与自建 kmod 源

`vermagic` 是内核和模块之间的兼容性字符串，模块加载时内核会逐字比对。OpenWrt 的算法是把
`target/linux/generic/kernel-6.12` 里 `HASH-xxx` 那几行做 md5，`01-prepare_base-mainline.sh`
按同一算法算出来写进 `.vermagic`，`build.sh` 打包 kmods 时用同一个公式命名目录：

```
md5                 946ca38f89a6f46ad5abc7df4327b90d
内核包版本 / 目录名  6.12.112~946ca38f89a6f46ad5abc7df4327b90d-r1
```

所以内核和 kmods 一定来自同一次构建、版本必然对得上；反过来，官方 release 的 kmod 一定对不上，
加载会报 `Invalid module format`。固件因此不使用官方 `targets` 源，而是换成自建的
<https://kmod.tatalvpai.vip/>（详见 [`kmods.md`](kmods.md)）。
