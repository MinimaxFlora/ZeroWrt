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
| `jool` | clang + 6.12 编不过 | 在 `25-config-common` 里 `is not set` |

其它 clang 相关的 `.config` 要求：

```
CONFIG_EXTRA_OPTIMIZATION=""
# CONFIG_PACKAGE_kselftests-bpf is not set
```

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

## vermagic 与官方 kmod 源

### 为什么要把 vermagic 对齐官方

`vermagic` 是内核和模块之间的兼容性标识，模块加载时内核会做字符串比对。OpenWrt 的算法是
把 `target/linux/generic/kernel-6.12` 里 `HASH-xxx` 那几行做 md5，所以我们一旦打了
BBRv3 / LRNG / SFE / bcm-fullcone 这些内核补丁，算出来的值就和官方 release 不一样：

```
自己算:  946ca38f89a6f46ad5abc7df4327b90d
官方:    b4125196ecec75391093e1e2edeba490   (25.12.6 x86/64)
```

结果就是官方源的 kmod 装得上但 `modprobe` 报 `Invalid module format`。

### 现在的做法（`01-prepare_base-mainline.sh`）

release 构建时优先对齐官方：

```bash
rel="${branch#v}"                       # v25.12.6 -> 25.12.6
curl -fsS "https://downloads.openwrt.org/releases/$rel/targets/x86/64/profiles.json"
jq -r '.linux_kernel.vermagic'          # -> b4125196…
```

拿到后写进 `.vermagic`（`kernel-defaults.mk` 会 `cp` 到内核目录），同时把官方 kmod 源地址
写到 `package/base-files/files/etc/zerowrt-kmods.url`。取不到（例如 snapshot 构建、断网）
就退回本地 md5 算法，不会中断构建。

### 官方 kmod 源

目录名格式是 `<内核版本>-<内核包 release>-<vermagic>`：

```
https://mirror.sjtu.edu.cn/openwrt/releases/25.12.6/targets/x86/64/kmods/6.12.112-1-b4125196ecec75391093e1e2edeba490/packages.adb
```

这条源由 `MinimaxFlora/default-settings` 的 `zzz-default-settings` 在首次开机时追加到
`/etc/apk/repositories.d/distfeeds.list`（顺带加同一版本的 `targets/x86/64/packages`），
幂等，重复执行不会重复写。

### 风险

vermagic 只是个**字符串校验**，不代表 ABI 真的一致。我们的内核打了 SFE / LRNG / BBRv3
补丁，如果装的官方 kmod 恰好落在被改动的子系统（netfilter conntrack、random、tcp 拥塞控制），
理论上存在崩溃风险。实践上装网卡/串口/文件系统类 kmod 是安全的；动 conntrack 的模块要谨慎。
