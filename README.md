# ZeroWrt

[简体中文](README_zh.md) · English

OpenWrt **25.12** firmware built from [openwrt/openwrt](https://github.com/openwrt/openwrt) by
GitHub Actions for **x86_64**, with an **online update (OTA) page** baked in. Prebuilt images and
update metadata are published to [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases);
the download site is [ota.tatalvpai.vip](https://ota.tatalvpai.vip/).

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release)](https://github.com/MinimaxFlora/ZeroWrt/releases)

## Documentation

| Doc | Content |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **Start here (AI/newcomers)**: layout, build chain, hard constraints |
| [`docs/architecture.md`](docs/architecture.md) | What a build actually does, step by step |
| [`docs/build.md`](docs/build.md) | Every flag / env var, local build commands |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF patches, olddefconfig hook, clang kernel |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | The `openwrt_caches` repo, asset naming, ordering |
| [`docs/ota.md`](docs/ota.md) | `ota.json` schema and generation |
| [`docs/release.md`](docs/release.md) | Release assets, image naming, publish flow |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 fullcone / custom nft patch set |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Known failure modes and their conclusions |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Workflow, commit style, three hard rules |
| [`SECURITY.md`](SECURITY.md) | Reporting + known risks (the public apk signing key) |
## What this repository is

This is the **build configuration**, not a copy of the OpenWrt tree. A workflow clones
[openwrt/openwrt](https://github.com/openwrt/openwrt) at build time, runs
[`zerowrt/build.sh`](zerowrt/build.sh) to patch the tree and swap in extra package sources,
compiles, and uploads the result to a release. The layout mirrors
[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script).

- Base: `openwrt/openwrt` — `release` tracks the latest `v25.12.x` tag, `snapshot` tracks the
  `openwrt-25.12` branch
- Kernel: **6.12**
- Target: `x86/64` (generic, EFI), image `*-squashfs-combined-efi.img.gz`
- Toolchain: **gcc 14 / 15 / 16** selectable (default 15), musl
- Build time: GitHub Actions, weekly schedule (Friday 18:00 UTC) plus manual dispatch
- Default address `10.0.0.1`, user `root`, password `password`
  (change it right after the first login)

## Features

| Area | What is included |
| --- | --- |
| Proxy / routing | PassWall, PassWall2 (nftables TProxy), nikki (mihomo-meta), sing-box, Xray-core, shadowsocks-rust, ShadowsocksR-libev, simple-obfs, v2ray-plugin, microsocks, ipt2socks, dns2socks, Haproxy, geoview |
| DNS | mosdns, smartdns, chinadns-ng, v2ray-geoip / geosite — split DNS works out of the box |
| Services | OpenList2, Lucky, frpc, ZeroTier, WireGuard, Samba4, SQM (CAKE), DDNS (Cloudflare / GoDaddy / FreeDNS), USB printer, AirConnect |
| Storage | DiskMan, btrfs / XFS / exFAT / F2FS tools, parted, smartmontools, zram-swap |
| System | ttyd (no login prompt on the LAN), Argon and Brutal themes (Brutal is the default), nano, yq, coreutils, ramfree |
| Update | **luci-app-ota**: check, download with SHA256 verification, `sysupgrade -T` pre-check, install with settings kept — plus a CLI (`ota`) |

Chinese translations are compiled in for the main LuCI apps.

## Download and install

1. Grab the latest image from [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64)
   or from the [download site](https://ota.tatalvpai.vip/).
2. Write it to disk or a USB stick (EFI boot):

   ```sh
   # Linux / macOS
   gunzip -c zerowrt-x86-64-generic-squashfs-combined-efi.img.gz | sudo dd of=/dev/sdX bs=4M status=progress
   ```

   On Windows use balenaEtcher or Rufus (DD mode) with the decompressed `.img`.

3. Boot the device. LuCI is at <http://10.0.0.1/>, SSH as `root` / `password`.
4. Grow the overlay if the disk is larger than the image: open **System → DiskMan**, select the root
   partition and use *Expand*, then reboot.

Verify the download against the `sha256sums` published with each release before flashing.

## Online update (OTA)

The firmware ships [luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota) and a default index
URL, so a fresh install can update itself without a USB stick:

- LuCI → **System → OTA Firmware Update**
- The page compares build timestamps from `/etc/ota/build.json` with the index entry
- Download is verified (SHA256) and pre-checked with `sysupgrade -T`; a bad image is discarded
- Install keeps the configuration by default (`sysupgrade`, settings preserved)

Command line equivalent:

```sh
ota info                  # local firmware + last check result
ota check                 # fetch the index and compare versions
ota download              # start the background download
ota status                # progress as JSON
ota apply --keep 1        # flash, keeping settings
```

The index lives at <https://ota.tatalvpai.vip/ota.json> (schema 2, one key per device; x86 uses
`x86_64+efi`). If GitHub is slow, pick an acceleration site under **OTA → Configuration**; the
default is `gh-proxy.tatalvpai.vip`.

### How the OTA wiring works

Every build writes its own identity into the image and publishes an index entry:

| Piece | Written by | Purpose |
| --- | --- | --- |
| `/etc/ota/build.json` | `zerowrt/build.sh` via `luci-app-ota/tools/embed_ota_meta.py` | device key, target, build timestamp |
| `/etc/uci-defaults/90-luci-app-ota` | same call (`--api-url`) | default index URL (only when unset; user changes win) |
| `ota.json` (release asset) | [`zerowrt/scripts/gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | merged index for all devices |
| `ota.json` (site) | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) workflow | what devices actually fetch |

The device key must match between `build.json` and the index — for x86 that is `x86_64` with an
`+efi` boot variant, routers use the profile name (for example `ruijie_rg-x60-new`).

## Build it yourself

1. Fork this repository.
2. Edit [`zerowrt/25-config-musl-x86`](zerowrt/25-config-musl-x86) (target/partitions),
   [`zerowrt/25-config-common`](zerowrt/25-config-common) (packages) or
   [`zerowrt/scripts/`](zerowrt/scripts) (source patches, extra repositories).
3. Run **Actions → Build release → Run workflow**. Inputs: `device` (`x86_64`), `version`
   (`release` / `snapshot-25.12`), `gcc_version` (`14` / `15` / `16`), `ccache`,
   `build_options`, `lan_addr`, `root_password`, `release_tag`.
4. The job publishes to the selected release tag (default `X86_64`); build logs stay with the run.

Local build (Linux):

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

### Kernel patches: BBRv3 + LRNG + BTF

Wired the way [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) does it: the
patches live in the repo and
[`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) drops them into
`target/linux/generic/` with `pushd` + `curl -Os`, one file per line, so the filename prefix defines
the apply order.

| Patches | Target | Effect |
| --- | --- | --- |
| `010-bbr3-0001…0020` (20) | `backport-6.12/` | upgrades `net/ipv4/tcp_bbr.c` to **BBRv3** in place |
| `011-LRNG-0000…0029` (30) | `hack-6.12/` | **LRNG** random implementation; kernel options are written into `config-6.12` by `01` |
| `990-btf-…`, `991-skip-…` | `hack-6.12/` | silence BTF module warnings, skip `struct module` size check |

All three are applied **unconditionally by default** (same as r4s) — there is no flag.
`ENABLE_LRNG=y` makes `01` append the LRNG kernel options to `config-6.12` and drops the legacy
`urandom-seed` / `urngd` packages.

Content comes from **[QiuSimons/YAOF](https://github.com/QiuSimons/YAOF)**'s 6.12 series (pinned at
`21d65ea`), renamed to r4s' `010-bbr3-` / `011-LRNG-` prefixes so the two can be compared line by
line.

Notes:

- BBRv3 adds no new config symbol — the algorithm keeps the name `bbr`, so the kernel symbol stays
  `CONFIG_TCP_CONG_BBR` (pulled in by `CONFIG_PACKAGE_kmod-tcp-bbr=y`, already present in
  [`25-config-common`](zerowrt/25-config-common)) and
  `/etc/sysctl.d/12-tcp-bbr.conf`'s `net.ipv4.tcp_congestion_control=bbr` then selects v3.
- LRNG must land in `hack/`: patches `0026~0029` are undo/revert patches that cancel OpenWrt's own
  backports, which only works in the backport → pending → hack order.
- **The LRNG options must go into `config-6.12` — do not use `CONFIG_KERNEL_LRNG`.** `generic-25.12/0006`
  does add `config KERNEL_LRNG` plus a `Kernel/Configure` hook, but OpenWrt first converts every
  `.config` `CONFIG_KERNEL_*` into `CONFIG_*` for the kernel `.config.target` (awk), and the hook then
  appends `CONFIG_LRNG=y` a second time. The duplicate makes kconfig print
  `warning: override: reassigning to symbol LRNG` and `* Restart config...*`, which turns into
  interactive prompts; CI has no stdin, so it dies at `KMSAN ... (NEW)` →
  `scripts/kconfig/Makefile:85: syncconfig Error 1` (exactly how the 2026-11-30 build failed).
  So `01` writes `config-6.12` directly and `.config` never contains `CONFIG_KERNEL_LRNG`; the kernel
  `make` in `build.sh` is additionally wrapped in `yes "" | make ...` as a safety net.
- Unlike r4s' 6.18 set, the 6.12 series needs `011-LRNG-0000` (scheduler backport) — without it
  `011-LRNG-0012` fails to apply on 6.12.118 (`Hunk #1 FAILED at 9`), so the `0000` and the
  `0026~0029` fixups are kept.
- Both touch the whole kernel tree and slow the kernel build noticeably. To disable one temporarily,
  comment out its `pushd … popd` block in
  [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) (no flags, on purpose,
  to stay identical to r4s).

### Cheat sheet vs sbwml/r4s_build_script

Every one of the 222 `$mirror/...` references in r4s' five scripts was compared against this repo.

**Ported (actually used here):** `generic-25.12/0001…0015`, `kernel-6.18/{bbr3,lrng,btf}` (as
`kernel-6.12`, 6.12 content, r4s naming), the three `clang/` package patches plus netatop's
`$(MAKE)`→`$(KERNEL_MAKE)` sed, `target-modify_for_aarch64_x86_64.patch` (`CPU_CFLAGS` →
`-O2 -mtune=generic`), `500-world-regd-5GHz.patch` (5G/6G NO-IR), `key2.tar.gz` (our own keys),
`nginx/*`, `files/root/*`, `files/etc/sysctl.d/*`, `generic/config-*`, and the frpc/natmap LuCI
patches.

**Skipped — already upstream, he just mirrors it:** `x86/patches-6.18/{100,103}` (byte-identical to
our `target/linux/x86/patches-6.12/`), `openwrt-6.x/modules/*.mk` (the upstream module packaging
files), `x86/config-6.18*` (we use upstream `config-6.12`), the musl `Relr` patch (musl 1.2.5 has
it), `perf/Makefile` and `kselftests-bpf/Makefile` (we build neither; kselftests-bpf is disabled in
clang mode).

**Skipped — 6.18-only, other boards, or unused features:** all of `kernel-6.18/**`;
`packages-patches/*…6.18…` (cryptodev, jool, ovpn-dco, libpfring, nat46/102, rtpengine,
ubootenv-nvram, v4l2loopback, gpio-*); the `xtables-addons` / `coova-chilli` / `dmx_usb_module`
fork swaps from `04-fix_kmod.sh` (none of those three is selected in this config); `mt76/**` (his is
6.18 + MT7927); `firewall4/**` and `luci/0001~0008` (opt-in features); and the misc
`dpdk/pcre/apk/opkg/sqm-scripts/coremark/glibc/netifd/rtc` bits.

### Kernel built with clang (`KERNEL_CLANG_LTO`)

`generic-25.12/0005-kernel-Add-support-for-llvm-clang-compiler.patch` is what makes this possible:

| File | Change |
| --- | --- |
| `config/Config-devel.in` | adds `CONFIG_KERNEL_CC` (string, default `$(TARGET_CC)`, only under `DEVEL`) |
| `include/kernel.mk` | `KERNEL_CC?=$(call qstrip,$(CONFIG_KERNEL_CC))`; if it contains `clang`, appends `LD="ld.lld" LLVM=1 LLVM_IAS=1` to `KERNEL_MAKE_FLAGS` (`clang-18` maps to `ld.lld-18`) |
| `include/package.mk` | when `KERNEL_CC` contains `clang`, `MAKE := $(KERNEL_MAKE)` so out-of-tree kmods use the same flags |

So `build.sh` only writes three config lines for `KERNEL_CLANG_LTO=y`:

```ini
CONFIG_KERNEL_CC="clang"          # "ccache clang" when ccache is on
CONFIG_EXTRA_OPTIMIZATION=""      # OpenWrt's default -falign-functions=32 is gcc-only
# CONFIG_PACKAGE_kselftests-bpf is not set
```

Requires `CONFIG_DEVEL=y` (written by `build.sh`), `clang` + `ld.lld` on the host (the workflow uses
`MinimaxFlora/actions@install-llvm`, clang 22) and a kernel that supports `LLVM=1` (6.12 does).

In clang mode [`05-fix-source.sh`](zerowrt/scripts/05-fix-source.sh) fixes three packages that end up
being compiled with clang (patches under [`zerowrt/patch/clang/`](zerowrt/patch/clang)):

| Patch | Purpose |
| --- | --- |
| `linux-atm/openwrt-fix-build-with-clang.patch` | 0005 redefines `MAKE` in clang mode and linux-atm includes `kernel.mk` before `package.mk`; the patch moves the include |
| `macremapper/100-macremapper-fix-clang-build.patch` | the module Makefile does not propagate clang's `CC`/`LD`; adds `CC=$(KERNEL_CC) LD=ld.lld` |
| `netatop/900-fix-build-with-clang.patch` | `-Wstrict-prototypes` fails with clang; adds `ccflags-y += -Wno-strict-prototypes` (shipped as a source patch in the package's `patches/`) |

> The last two are specific to this config: `25-config-musl-x86` enables `CONFIG_ALL_KMODS=y` +
> `CONFIG_ALL_NONSHARED=y`, so `kmod-macremapper=m` and `kmod-netatop=m` really are built; sbwml's
> config has no `ALL_*`, which is why those two patches are unused in his repo.

> Despite the name, this only switches the kernel compiler to clang/LLVM — it does not enable kernel
> LTO. Real ThinLTO would need `CONFIG_LTO_CLANG_THIN=y`, which is a much touchier combination and
> is not enabled, following r4s.

### generic-25.12 patch series

[`00-prepare_base.sh`](zerowrt/scripts/00-prepare_base.sh) applies 15 OpenWrt patches in numeric
order ([`zerowrt/patch/generic-25.12/`](zerowrt/patch/generic-25.12)): UPX tools + rootfs
compression (0001/0002), r/w UCI files (0003), local kmod source (0004), kernel clang support
(0005), the trimmed `CONFIG_KERNEL_LRNG` hook (0006 — the `kernel-defaults.mk` hunk was removed),
missing 6.11 config (0007), meson platform variable (0008), squashfs lz4/zstd (0009/0011),
PREEMPT_RT (0010), module symvers (0012), gcc 16 (0013), mold 2.41.0 (0014), lz4 by default (0015).

`ENABLE_UPX=y` places [`zerowrt/generic/upx_list.txt`](zerowrt/generic/upx_list.txt) at the source
root, which is what the UPX patches key on (off by default).

### apk signing keys

[`zerowrt/patch/key2.tar.gz`](zerowrt/patch/key2.tar.gz) holds **this project's own** EC P-256 key
pair (not sbwml's):

| File | Purpose |
| --- | --- |
| `private-key.pem` | signs `packages.adb` via `apk mkndx --sign` |
| `public-key.pem` | installed by `package/base-files` into `/etc/apk/keys/` — the device trusts it |
| `kmod-sign` | helper that rebuilds and signs the index when repackaging kmods (`bash kmod-sign <dir>`) |

`rules.mk` hardcodes `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem` and
`BUILD_KEY_APK_PUB=$(TOPDIR)/public-key.pem`, so unpacking both at the source root is enough for
`package/Makefile` to sign with your key (`CONFIG_SIGNED_PACKAGES`, default y, is written explicitly
by `build.sh` when the private key is present).

Rotate the key like this:

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key2.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ The private key lives in the repo, so anyone with access can sign packages your firmware
> trusts. Keep the repo private, or move `key2.tar.gz` to a GH secret / private release asset.

### Toolchain cache

Prebuilt toolchains live in **[MinimaxFlora/openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches)**:

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

With `BUILD_FAST=y`, `build.sh` tries the matching archive from release tag `openwrt-25.12` first.
A cache miss only prints a warning and falls back to a full build — it never fails the run.
Override the location with `ZEROWRT_TOOLCHAIN_URL`.

### About gcc 16

The 25.12 tree ships gcc 14/15; gcc 16 needs
[`zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch),
applied unconditionally by `00-prepare_base.sh` (same approach as upstream sbwml).
[`05-fix-source.sh`](zerowrt/scripts/05-fix-source.sh) adds the gcc 15/16 fixes for xl2tpd,
elfutils, libwebsockets and bash. After `make defconfig`, `build.sh` verifies that the requested
gcc version really landed in `.config` and aborts otherwise, instead of silently building with the
default.

## Repository layout

```
.github/workflows/build-release.yml   # build → package → ota.json → release
build.sh                              # entry point (forwards to zerowrt/build.sh)
zerowrt/
  build.sh                            # clone/patch/configure/compile
  scripts/
    00-prepare_base.sh                # generic-25.12 patches, base system, drivers, nginx
    01-prepare_base-mainline.sh       # AutoCore, kernel vermagic, BBRv3/LRNG/BTF patches
    02-prepare_package.sh             # packages, themes, OTA plugin
    05-fix-source.sh                  # gcc 15/16, LTO, mold, musl fixes
    10-custom.sh                      # optional personal hook
    gen_ota_index.py                  # builds/merges ota.json from a firmware directory
  25-config-musl-x86                  # x86_64 platform config
  25-config-common                    # shared package config
  generic/                            # bpf / lto / mold / dpdk / wwan / upx_list fragments
  files/                              # files baked into the image (banner, bashrc, sysctl)
  nginx/                              # LuCI nginx templates
  patch/
    kernel-6.12/bbr3/                 # 20 BBRv3 patches (010-bbr3-*)
    kernel-6.12/lrng/                 # 30 LRNG patches (011-LRNG-*)
    kernel-6.12/btf/                  # 2 BTF patches (990/991)
    generic-25.12/                    # 15 generic OpenWrt patches (0001~0015)
    key2.tar.gz                       # apk signing keys (private/public + kmod-sign)
    frpc/ natmap/                     # LuCI plugin patches
tags/openwrt-tag.sh                   # fetch the latest v25.12.x tag
tags/v25                              # tag currently in use
```

## FAQ

**Only an EFI image?** Yes. ZeroWrt x86 builds the `combined-efi` image; there is no legacy BIOS
image in the release, so boot the target with UEFI enabled.

**The disk is bigger than the image.** Expand the overlay partition with DiskMan (or `cfdisk` +
`resize2fs`/`mkfs.f2fs`) after the first boot.

**How do I change the LAN address?** LuCI → Network → Interfaces → LAN, or
`uci set network.lan.ipaddr=...`.

**OTA says "no firmware for this device".** The index key does not match. Open the OTA page and
read *Device key*, then check that the same key exists in
<https://ota.tatalvpai.vip/ota.json>; you can also set it manually under OTA → Configuration.

**How do I add another device?** Drop a `25-config-musl-<device>` into `zerowrt/`, add a `case`
branch and the device name in `build.sh` (`SUPPORTED_BOARDS`), and add it to the `device` options
of `.github/workflows/build-release.yml`.

## Credits

Built on [openwrt/openwrt](https://github.com/openwrt/openwrt); the script layout follows
[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script). Packages come from
PassWall, [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki),
[sbwml](https://github.com/sbwml) (mosdns, openlist2, diskman, airconnect, golang/rust),
[gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky),
[jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) and
[luci-theme-brutal](https://github.com/MinimaxFlora/luci-theme-brutal). Each component keeps its
own license; the scripts in this repository are provided as-is, without warranty.
