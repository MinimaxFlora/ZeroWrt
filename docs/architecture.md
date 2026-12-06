# Architecture: what happens in a build

## Overview

```
GitHub Actions (build-release.yml)               local
        │                                           │
        └──────────────► zerowrt/build.sh ◄─────────┘
                              │
      ┌───────────────────────┼────────────────────────────┐
      │                       │                            │
  fetch scripts         clone source                 toolchain
  (mirror)              openwrt v25.12.x           openwrt_caches
      │                       │                    toolchain_*.tar.zst
      ▼                       ▼                            │
  00/01/02/05/10  ──────► patch / edit source / add packages │
      │                       │                            │
      └──────────► merge .config (common+device+generic) ◄──┘
                              │
                        make defconfig
                              │
                     verify CONFIG_GCC_USE_VERSION_16=y
                              │
               unpack key.tar.gz → CONFIG_SIGNED_PACKAGES=y
                              │
                        make -j world
                              │
                     bin/targets/x86/64/*  +  ota-meta.json
```

## Stage 1: first half of `build.sh` (fetch and prepare)

1. **Parse arguments**: `release|snapshot-25.12` + `x86_64`, plus a set of `ENABLE_*` environment variables.
   gcc version precedence: `ZEROWRT_GCC_VERSION` > `USE_GCC16/USE_GCC15/USE_GCC14` > default 15.
2. **Mirror**: defaults to `raw.githubusercontent.com/MinimaxFlora/ZeroWrt/openwrt-25.12`;
   `ZEROWRT_MIRROR` overrides it; falls back automatically if the probe fails. In CI, caddy runs on `127.0.0.1:8080`.
3. **Clone source**: `release` → `git clone -b v25.12.x --depth=1`; `snapshot-25.12` → branch.
4. **feeds**: write `feeds.conf`; packages/luci/routing/telephony/video are all **pinned to fixed commits**.
5. **Toolchain cache** (`BUILD_FAST=y`): download `toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst`
   and unpack it into the current directory (it contains `build_dir/ dl/ staging_dir/ tmp/`).
6. **Assemble `.config`**: `25-config-common` + `25-config-musl-<device>` + `generic/config-*`
   (selected by `ENABLE_BPF/LTO/MOLD/DPDK/WWAN/GLIBC`) + switches written by scripts (`CONFIG_TARGET_*`,
   `CONFIG_SIGNED_PACKAGES`, `CONFIG_GCC_USE_VERSION_*`, ...).
7. `make defconfig`, then **verify** that `CONFIG_GCC_USE_VERSION_16=y` is really in `.config`
   (if not, the gcc16 patch did not take effect; exit immediately).

## Stage 2: the five scripts (fixed order)

| Script | Responsibility | Typical actions |
| --- | --- | --- |
| `00-prepare_base.sh` | General rework | apply 15 `generic-25.12` patches + 8 `patch/luci` UI patches + the `patch/firewall4` patch set + clone `nft-fullcone`/`nat6`/`natflow`/`shortcut-fe`; UPX/mold/LTO sed; `target-modify` (`CPU_CFLAGS=-O2 -mtune=generic`); `wireless-regdb` 6GHz; LAN IP, hostname, timezone, root password |
| `01-prepare_base-mainline.sh` | Kernel and platform | clone autocore; `.vermagic` handling; 20 BBRv3 patches → `backport-6.12`; 30 LRNG patches → `hack-6.12`; 2 BTF patches → `hack-6.12`; **insert the olddefconfig hook** |
| `02-prepare_package.sh` | Add third-party packages | clone golang/rust/node/docker/luci-app-*/drivers/helloworld...; change default config |
| `05-fix-source.sh` | Fix compilation | clang section (xtables-addons / netatop / dmx_usb_module / macremapper / coova-chilli / linux-atm, Realtek marked `@BROKEN`); gcc15/16 section (xl2tpd, elfutils, libwebsockets, bash); libsodium, haproxy, ksmbd |
| `10-custom.sh` | User hook | empty by default, left to you |

## Stage 3: `.config` merge rules

```
25-config-common        ← shared package list (luci, nginx, docker, themes...)
25-config-musl-x86      ← target platform (CONFIG_TARGET_x86=y etc.) + partition sizes
generic/config-bpf      ← appended when ENABLE_BPF=y
generic/config-lto      ← ENABLE_LTO=y
generic/config-mold     ← ENABLE_MOLD=y
generic/config-dpdk     ← ENABLE_DPDK=y
echo in scripts/*       ← TARGET, SIGNED_PACKAGES, GCC_USE_VERSION, CCACHE...
```

Later entries override earlier ones; `make defconfig` then converges once more along the Kconfig dependency graph.

## Stage 4: compile and finish

- `make -j$(nproc+1) IGNORE_ERRORS="n m"` (stdout is saved through `tee` for failure diagnosis)
- On failure: `dump_package_logs` + `diag_failed_pkgs_from_log` (rebuild each failed package with `V=s`)
- On success: call `luci-app-ota/tools/embed_ota_meta.py` to generate `ota-meta.json`,
  then copy `ota-meta.json` to `bin/targets/x86/64/`
- Success criterion: `bin/targets/*/*/sha256sums` exists

## Stage 5: workflow packaging

```
Compile OpenWrt → Prepare firmware files(rename to zerowrt-*, collect manifest/config) →
Generate OTA index(gen_ota_index.py --dir rom) → Create release notes →
Upload package build logs(always) → Upload artifact → ncipollo/release-action
```

Naming rule: `openwrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz`
→ strip the `openwrt-<ver>-` prefix, add a `zerowrt-` prefix
→ `zerowrt-x86-64-generic-squashfs-combined-efi.img.gz`.

## Design tradeoffs

| Tradeoff | Reason |
| --- | --- |
| x86_64 only | there is no `25-config-musl-*` for other platforms, and `build.sh` only has x86_64 in its case statement |
| kernel patches applied unconditionally | BBRv3/LRNG/BTF have no switch, same as r4s; `ENABLE_LRNG` only writes `CONFIG_KERNEL_LRNG` and disables `urandom-seed`/`urngd` |
| toolchain cache kept external | the toolchain takes 30-60 minutes; with the cache the firmware build drops from 3h to ~3h (most of it is package compilation), but the repeated toolchain build is avoided |
| `IGNORE_ERRORS` | tolerates non-critical package failures like r4s; a dependency package failure still aborts, so the script must be able to print the failure reason |

## Stage N: kmods packaging and distribution

After `make` finishes, `build.sh` does one more thing (skipped when `NO_KMOD=y`):

```bash
kmodpkg_name="${kernel_version}~${kmod_hash}-r1"   # same source as the kernel package version
cp -a bin/targets/x86/64/packages "$kmodpkg_name"
bash kmod-sign "$kmodpkg_name"                     # rebuild + sign packages.adb
kmod_archive="x86_64-${kernel_version}-${kmod_hash}-r1.tar.gz"
tar zcf "$kmod_archive" "$kmodpkg_name"
```

Then the workflow:

```
Upload kmods to kmod-snapshot  →  repository_dispatch "sync"
                                    ├─ openwrt_core      → kmod.tatalvpai.vip
                                    └─ Zerowrt-Website   → ota.tatalvpai.vip/ota.json
```

`kmod_hash` is the md5 written into `.vermagic`, so the directory name, the kernel package version, and
`grep kernel /etc/apk/world` inside the firmware all agree, and only then can `default-settings` assemble the
source URL directly. See [`kmods.md`](kmods.md) for details.
