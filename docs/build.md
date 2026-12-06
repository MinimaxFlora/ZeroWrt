# Build parameters and environment variables

## Command line

```bash
bash zerowrt/build.sh <version> <device>
```

| Parameter | Values | Description |
| --- | --- | --- |
| `version` | `release` / `snapshot-25.12` | `release` = latest `v25.12.x` tag; `snapshot-25.12` = `openwrt-25.12` branch |
| `device` | `x86_64` | only one for now (`SUPPORTED_BOARDS`) |

## Environment variables

| Variable | Default | Effect |
| --- | --- | --- |
| `BUILD_FAST` | - | `y`: download the prebuilt toolchain from `openwrt_caches`; falls back to a full build on failure |
| `BUILD` | `y` | `n`: only generate `.config` and exit (no compile) |
| `BUILD_TOOLCHAIN` | - | `y`: only build the toolchain and package it as `toolchain-cache/*.tar.zst` (for the cache repository) |
| `USE_GCC14/15/16` | 15 | select the gcc version (`ZEROWRT_GCC_VERSION` takes precedence) |
| `ENABLE_LTO` | - | `y`: `CONFIG_USE_LTO` + kernel clang LTO related settings |
| `ENABLE_MOLD` | - | `y`: link with mold |
| `ENABLE_BPF` | - | `y`: BPF/BTF kernel options + `kmod-sched-bpf` etc. |
| `ENABLE_LRNG` | - | `y`: write `CONFIG_KERNEL_LRNG=y`, disable `urandom-seed`/`urngd` |
| `KERNEL_CLANG_LTO` | - | `y`: `CONFIG_KERNEL_CC="clang"` + kernel ThinLTO (the runner must have clang installed) |
| `ENABLE_OTA` | - | `y`: generate `ota-meta.json` (`embed_ota_meta.py`) |
| `ENABLE_UPX` | - | `y`: compress the binaries in `upx_list.txt` with UPX (`00` applies the UPX patch) |
| `ENABLE_DPDK` | - | `y`: add `generic/config-dpdk` (dpdk-tools etc.) |
| `ENABLE_GLIBC` | - | `y`: use glibc together with `25-config-<libc>-<device>` |
| `ENABLE_CCACHE` | - | `y`: `CONFIG_CCACHE=y` (do not call it `CCACHE`, see troubleshooting) |
| `NO_KMOD` | - | `y`: do not build kernel modules (for debugging) |
| `LAN` | `10.0.0.1` | default LAN address (written into `config_generate` and nginx) |
| `ROOT_PASSWORD` | `password` | default root password (`openssl passwd -5`) |
| `ZEROWRT_MIRROR` | raw.githubusercontent | download source for config/scripts/patches. In CI it is `http://127.0.0.1:8080` (caddy) |
| `ZEROWRT_GCC_VERSION` | 15 | set the gcc version directly (used by the workflow) |
| `ZEROWRT_TOOLCHAIN_URL` | `openwrt_caches` release | toolchain cache URL |
| `TOOLCHAIN_CACHE_REPO` | `MinimaxFlora/openwrt_caches` | cache repository |
| `TOOLCHAIN_CACHE_TAG` | `openwrt-25.12` | cache release tag |

## The default set (= r4s defaults)

```
BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y
```

Matches the default value of `build_options` in the workflow.

## Local examples

```bash
# config check only
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64

# full build (with cached toolchain)
USE_GCC16=y BUILD_FAST=y ENABLE_LTO=y ENABLE_MOLD=y ENABLE_BPF=y ENABLE_LRNG=y \
  KERNEL_CLANG_LTO=y LAN=10.0.0.1 ROOT_PASSWORD=password \
  bash zerowrt/build.sh release x86_64

# no cache (build the toolchain from source, 30-60 minutes slower)
USE_GCC16=y BUILD_FAST=n bash zerowrt/build.sh release x86_64

# just to refresh the toolchain cache
BUILD_TOOLCHAIN=y ENABLE_LTO=y ENABLE_BPF=y ENABLE_MOLD=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64
# artifact: openwrt/toolchain-cache/toolchain_musl_x86_64_gcc-16.tar.zst
```

## Build machine dependencies

```bash
sudo apt-get install -y build-essential clang flex bison g++ gawk \
  gcc-multilib g++-multilib gettext git libncurses-dev libssl-dev \
  python3-distutils rsync unzip zlib1g-dev file wget zstd
```

CI uses `MinimaxFlora/actions@openwrt-build-setup` + `@install-llvm` (installs clang + lld + llvm).

## Workflow inputs

`.github/workflows/build-release.yml` (`workflow_dispatch`):

| Input | Default | Description |
| --- | --- | --- |
| `device` | `x86_64` | |
| `version` | `release` | `release` / `snapshot-25.12` |
| `gcc_version` | `15` | `14` / `15` / `16` |
| `ccache` | `false` | whether to use the ccache directory cache |
| `build_options` | the default set above | space separated |
| `lan_addr` | `10.0.0.1` | |
| `root_password` | `password` | |
| `release_tag` | empty | when empty, `X86_64` / `X86_64-snapshot` |

There is also a scheduled job: `schedule: 0 18 * * 5` (Friday 18:00 UTC).

## Compile a single package (for debugging)

```bash
ZEROWRT_ONLY_PACKAGE=package/feeds/packages/xtables-addons \
  bash build.sh release x86_64
```

It runs `tools/install` → `toolchain/install` → `target/linux/prepare` → `target/linux/compile` first, then
compiles only the given package (`V=s`) and prints the log tail and the resulting `.ko`.
Useful to validate a package change (much faster than a full 3.5-hour build). All other environment variables still apply.

## External repositories

The build pulls packages from these repositories (all can be replaced with your own fork):

| Path | Source |
| --- | --- |
| `package/system/autocore` | `sbwml/autocore-arm` |
| `package/new/default-settings` | `MinimaxFlora/default-settings` |
| `package/new/nft-fullcone` | `MinimaxFlora/nft-fullcone` |
| `package/new/natflow` | `MinimaxFlora/package_new_natflow` |
| `package/new/shortcut-fe` | `MinimaxFlora/shortcut-fe` |
| `package/new/nat6` | `sbwml/packages_new_nat6` |
| `feeds/luci/applications/luci-app-sqm` | `MinimaxFlora/luci-app-sqm` |
| `feeds/packages/net/xtables-addons` | `MinimaxFlora/kmod_packages_net_xtables-addons` |
| `feeds/packages/net/helloworld` | `sbwml/openwrt_helloworld` |
