# Contributing

This repository is **ZeroWrt**: a set of build scripts that turn
`openwrt/openwrt` **v25.12.x** into an x86_64 firmware image. The layout follows
[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script), but the target here is
**x86/64 with kernel 6.12**.

Before you start, read:

1. [`docs/ai-quickstart.md`](docs/ai-quickstart.md) — five minutes on the layout and the hard constraints
2. [`docs/architecture.md`](docs/architecture.md) — what a build does, and which script owns what
3. [`docs/troubleshooting.md`](docs/troubleshooting.md) — known failure modes, most "random" failures are in there

## Repository layout (look here before touching anything)

```
build.sh -> zerowrt/build.sh        # root entry point is a symlink, same as r4s
zerowrt/
  build.sh                          # main script: clone openwrt / feeds / toolchain cache / run scripts / build
  scripts/00-prepare_base.sh        # generic-25.12 patches + sed edits + out-of-tree tweaks
  scripts/01-prepare_base-mainline.sh # autocore / vermagic / BBRv3 / LRNG / BTF kernel patches
  scripts/02-prepare_package.sh     # clone third-party packages (luci-app-*, drivers, helloworld, ...)
  scripts/05-fix-source.sh          # source-level fixes for clang and gcc16
  scripts/10-custom.sh              # your own hook
  scripts/gen_ota_index.py          # generates ota.json
  patch/                            # every patch, see docs/kernel.md
  25-config-common                  # .config fragment shared by all devices
  25-config-musl-x86                # x86_64-specific fragment
  generic/                          # config-bpf / config-lto / config-mold / config-dpdk ...
  files/  nginx/                    # files packed into the image, and the nginx config
```

## Building locally

Dependencies (Debian/Ubuntu):

```bash
sudo apt-get install -y build-essential clang flex bison g++ gawk gcc-multilib \
  g++-multilib gettext git libncurses-dev libssl-dev python3-distutils rsync unzip \
  zlib1g-dev file wget zstd
```

Minimal check (only generates `.config`, does not compile):

```bash
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y \
USE_GCC16=y bash zerowrt/build.sh release x86_64
```

Full build:

```bash
USE_GCC16=y BUILD_FAST=y bash zerowrt/build.sh release x86_64
```

The complete flag list is in [`docs/build.md`](docs/build.md).

## Three hard rules

### 1. Changed a script? Rebuild the toolchain cache

`BUILD_FAST=y` downloads `toolchain_musl_x86_64_gcc-<ver>[_ccache].tar.zst` from
[MinimaxFlora/openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches).
**The cache must match the scripts**, otherwise the build behaves unpredictably.

The order is always:

```
edit scripts → push ZeroWrt → run openwrt_caches gcc14/15/16 → all three green → trigger the firmware build
```

The `openwrt_caches` workflows also re-run themselves when their own files change
(`on: push: paths:`).

### 2. Kernel patches target 6.12 only

The target is `x86/64` with kernel **6.12** (`KERNEL_PATCHVER:=6.12`).
`patch/kernel-6.12/{bbr3,lrng,btf}` are all for 6.12; upstream 6.18 patches **cannot** be dropped in.

OpenWrt decides the order: `backport-6.12` → `pending-6.12` → `hack-6.12`, which is why LRNG must live
in `hack-6.12` (it reverts the backport).

### 3. Do not break the `CONFIG_KERNEL_*` boundary

- `CONFIG_KERNEL_<SYM>` in `.config` is rewritten by awk into `CONFIG_<SYM>` in the kernel `.config.target`
- Writing the same symbol again from a `Kernel/Configure` hook is a **duplicate assignment** → kconfig
  prints `Restart config` and starts asking interactively; CI has no stdin and fails

This has bitten us more than once — see
[`docs/troubleshooting.md`](docs/troubleshooting.md#1-kconfig-restart-config).

## Commit style

```
fix|feat|chore|docs|revert(scope): one-line summary

Body: symptom / cause / fix / how it was verified
```

Common scopes: `kernel`, `clang`, `pkg`, `build`, `ci`, `release`, `deps`, `lrng`.

## Adding a device

1. Add `25-config-musl-<device>` under `zerowrt/`
2. Add a `case "$device"` branch in `zerowrt/build.sh` and register the name in `SUPPORTED_BOARDS`
3. Add the option to the `device` input of `.github/workflows/build-release.yml`
4. Move anything x86-specific out of `25-config-common` into `25-config-musl-x86`

## Security

**The repository contains an apk signing private key** (`private-key.pem` inside
`zerowrt/patch/key.tar.gz`). It is public, so anyone can sign packages this firmware would trust.
Never put a real private key in a public repository — details and impact in
[`SECURITY.md`](SECURITY.md).
