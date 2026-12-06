# Kernel: BBRv3 / LRNG / BTF and the clang kernel

Target kernel: **linux 6.12** (`KERNEL_PATCHVER:=6.12`, current tag is 6.12.112).

## Patch list

| Directory | Count | Installed to | Contents |
| --- | --- | --- | --- |
| `patch/kernel-6.12/bbr3/` | 20 | `target/linux/generic/backport-6.12/010-bbr3-*` | TCP BBRv3 (in-place upgrade of `tcp_bbr.c`, `TCP_CONG_WANTS_CE_EVENT`, x86 CFI/BPF adaptation) |
| `patch/kernel-6.12/lrng/` | 30 | `target/linux/generic/hack-6.12/011-LRNG-*` | Linux Random Number Generator (new RNG implementation) |
| `patch/kernel-6.12/btf/` | 2 | `target/linux/generic/hack-6.12/99x-*` | Silence BTF module warnings, skip the `struct module` size check |

All three groups are **applied unconditionally by default** (same as r4s, no switch). `ENABLE_LRNG` only writes
`CONFIG_KERNEL_LRNG=y` and turns off `urandom-seed`/`urngd`.

## Why LRNG must live in `hack-6.12`

The OpenWrt apply order is `backport-<ver>` → `pending-<ver>` → `hack-<ver>`.
`0026~0029` in LRNG are **undo/revert** patches that roll back OpenWrt's own backports,
which only works when applied in the last step (`hack`).

In addition, the 6.12 set **must include `011-LRNG-0000`** (scheduler backport):

```
$ patch -p1 < 011-LRNG-0012-...   # when 0000 is removed
Hunk #1 FAILED at 9.
```

So the list carries `0000` and `0026~0029` more than the 6.18 version on r4s (`0001~0025`).

## How the LRNG config takes effect

`generic-25.12/0006-build-kernel-add-out-of-tree-kernel-config.patch` does three things:

1. adds `config KERNEL_LRNG` to `config/Config-devel.in`
2. adds a `# CLANG` block in `Kernel/Configure` of `include/kernel-defaults.mk` (writes LTO/RANDSTRUCT when clang is used)
3. adds `# BTF` and `# LRNG` blocks in the same place: when `CONFIG_KERNEL_LRNG=y` the whole
   `CONFIG_LRNG*` group is appended to the kernel `.config.set`

So `build.sh` only needs to write `CONFIG_KERNEL_LRNG=y`; the rest is handled by the hook, which is how r4s does it.

### Pitfall: duplicate assignment

`CONFIG_KERNEL_LRNG=y` in `.config` is turned by OpenWrt's awk into
`CONFIG_LRNG=y` in `.config.target`, and the hook appends it once more → kconfig considers the config changed:

```
.config:9539:warning: override: reassigning to symbol LRNG
* Restart config...
KMSAN ... (NEW) make[8]: *** [scripts/kconfig/Makefile:85: syncconfig] Error 1
```

`CONFIG_LRNG` / `CONFIG_RANDOM_DEFAULT_IMPL` are **choice** symbols in the LRNG patches;
a duplicate assignment is the easiest way to trigger this.

**Fallback**: `01` inserts the following at the start of `Kernel/CompileModules/Default` and `Kernel/CompileImage/Default`

```make
$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true
```

It writes every symbol into `.config` at its default value, so the later `syncconfig` has no "new symbols" to ask about and leaves at most a warning.
The make call in `build.sh` also wraps `yes "" | make ...` as a second safety net.

## clang kernel (`KERNEL_CLANG_LTO=y`)

`generic-25.12/0005-kernel-Add-support-for-llvm-clang-compiler.patch` provides:

- `config KERNEL_CC` (string, visible under DEVEL)
- when `KERNEL_CC` contains `clang`, appends `LD="ld.lld" LLVM=1 LLVM_IAS=1` to kbuild
- `MAKE := $(KERNEL_MAKE)` in `include/package.mk`

The last item makes **package builds** use the kernel make variables too, so a few packages need individual fixes:

| Package | Problem | Fix (`05` clang section) |
| --- | --- | --- |
| `linux-atm` | `kernel.mk` is included before `package.mk`; the reversed order does not compile | apply `patch/clang/linux-atm/...` to move the include after |
| `macremapper` | module Makefile does not carry the clang `CC`/`LD` | `patch/clang/macremapper/...` |
| `netatop` | uses `$(MAKE)`; the module errors out on `-Wstrict-prototypes` | `sed MAKE→KERNEL_MAKE` + `patch/clang/netatop/...` |
| `xtables-addons` | the fork skips `Makefile.extra`, so `XA_ABSTOPSRCDIR` is empty | use `MinimaxFlora/kmod_packages_net_xtables-addons@openwrt-25.12` (patch 0008 switches to `include $(src)/../mconfig`) |
| `coova-chilli` / `dmx_usb_module` | same as above | switch to sbwml's fork |
| `rtl8812au-ct` / `rtl8852au` / `rtl8822cs` | Realtek drivers are incompatible | mark `@BROKEN` |

Other clang-related `.config` requirements:

```
CONFIG_EXTRA_OPTIMIZATION=""
# CONFIG_PACKAGE_kselftests-bpf is not set
```

### jool (NAT64 / SIIT)

jool does not need to be written in `25-config-common`: the generated Kconfig is

```
config PACKAGE_kmod-jool-netfilter
	default m if ALL||ALL_NONSHARED||ALL_KMODS
config PACKAGE_jool-tools-netfilter
	default m if ALL||ALL_NONSHARED
```

So `CONFIG_ALL_KMODS=y` / `CONFIG_ALL_NONSHARED=y` in `25-config-musl-x86` already select it
as `=m`: it is built into the kmods / addon feed but not into the firmware; when needed run
`apk add kmod-jool-netfilter jool-tools-netfilter`. To have it in the image out of the box, write `=y` explicitly.

Upstream `net/jool` is 4.1.15 and ships `100-fix-compilation-warning-simple-fix.patch`
(`PTR_AS_UINT_TYPE` → `uintptr_t`); the source already switches on the kernel version between
`flowi4_dscp`/`flowi4_tos` and `timer_delete_sync`/`del_timer_sync`, so 6.12 needs no extra patch.

One more package-level patch applied in `05` is needed, `patch/jool/0001-jool-Makefile-modpost-see-common-symvers.patch`:
jool's `Build/Compile` compiles common / nat64 / siit in three separate `make M=` calls; nat64 and siit reference
symbols exported by common such as `jool_nat64_get`, but each call only reads the kernel `Module.symvers`, so modpost reports
`jool_nat64_get ... undefined!` and fails outright. The patch passes the common `Module.symvers` through
`KBUILD_EXTRA_SYMBOLS` and adds `KBUILD_MODPOST_WARN=1` as a fallback, following sbwml's approach.

**Do not** copy sbwml's `900-fix-build-with-linux-6.18.patch`: it writes those two places for `flowi4_dscp` /
`timer_delete_sync` straight to the 6.18 new API, which does not exist on 6.12 and fails to compile instead.

## gcc16

`generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch` brings in gcc 16.1.0 +
`toolchain/gcc/patches-16.x/*`. The accompanying package fixes are in the gcc16 section of `05`:

| Target | Patch |
| --- | --- |
| `package/libs/elfutils` | `900-fix-gcc16-null-dereference-with-lto.patch` |
| `feeds/packages/libs/libwebsockets` | `900-fix-build-for-gcc-16.patch` |
| `feeds/packages/utils/bash` | `PKG_BUILD_FLAGS:=no-lto` |
| `feeds/packages/net/xl2tpd` | `TARGET_CFLAGS += -std=gnu17` |

After `make defconfig`, `build.sh` verifies `CONFIG_GCC_USE_VERSION_16=y` and
exits immediately if it is not in effect (to prevent "thinking gcc16 was built when the default was used").

## Verifying that the patches apply

```bash
# download the matching kernel source
curl -LO https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.12.112.tar.xz
tar -xf linux-6.12.112.tar.xz -C /tmp
cd /tmp/linux-6.12.112
for p in /path/to/ZeroWrt/zerowrt/patch/kernel-6.12/bbr3/*.patch; do
  patch -p1 --forward < "$p" || echo "FAIL $p"
done
```

Verification result recorded in this document: bbr3 **20/20** and lrng **30/30** apply (offset only;
`011-LRNG-0022` has one fuzz 1).

## vermagic and the self-built kmod feed

`vermagic` is the compatibility string between the kernel and its modules; the kernel compares it byte for byte on load. OpenWrt's algorithm takes the md5 of
the `HASH-xxx` lines in `target/linux/generic/kernel-6.12`; `01-prepare_base-mainline.sh`
computes it with the same algorithm and writes it into `.vermagic`, and `build.sh` names the directory with the same formula when packing kmods:

```
md5                 946ca38f89a6f46ad5abc7df4327b90d
kernel package version / directory name  6.12.112~946ca38f89a6f46ad5abc7df4327b90d-r1
```

So the kernel and the kmods always come from the same build and the versions always match; conversely, a kmod from the official release never matches
and loading it reports `Invalid module format`. The firmware therefore does not use the official `targets` feed but the self-built
<https://kmod.tatalvpai.vip/> instead (see [`kmods.md`](kmods.md) for details).
