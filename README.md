<div align="center">

<p align="center">
  <img src="docs/assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 25.12 · GCC 14/15/16 · BBRv3 + LRNG kernel · built-in OTA</b><br>
  Fully automated <b>x86_64</b> firmware built by GitHub Actions.
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/MinimaxFlora/ZeroWrt/openwrt-25.12?color=purple)](https://github.com/MinimaxFlora/ZeroWrt/commits/openwrt-25.12)

[![Kernel](https://img.shields.io/badge/kernel-6.12-informational)](#-inside-the-kernel)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%C2%B7%20EFI-informational)](#-download--install)
[![Toolchain](https://img.shields.io/badge/toolchain-gcc%2014%20%7C%2015%20%7C%2016-informational)](#-build-it-yourself)
[![OTA](https://img.shields.io/badge/OTA-luci--app--ota-brightgreen)](https://github.com/MinimaxFlora/luci-app-ota)

[简体中文](README_zh.md) · [繁體中文](README_zh_TW.md) · English · [日本語](README_ja.md) · [한국어](README_ko.md)

[**Download**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) ·
[**Mirror site**](https://ota.tatalvpai.vip/) ·
[**Update index**](https://ota.tatalvpai.vip/ota.json) ·
[**Package feed**](https://opkg.tatalvpai.vip/) ·
[**kmods feed**](https://kmod.tatalvpai.vip/) ·
[**Docs**](docs/README.md)

</div>

---

## ✨ Highlights

| | |
| --- | --- |
| 🧠 **Kernel** | 6.12 + **BBRv3** (20 patches, in-place upgrade) + **LRNG** (30 patches) + BTF fixes, all on by default |
| ⚙️ **Toolchain** | gcc **14 / 15 / 16**, musl; optional **clang/LLVM** kernel build (`KERNEL_CLANG_LTO`) |
| 🚀 **Build** | GitHub Actions, weekly Friday 18:00 UTC schedule + manual; `BUILD_FAST` reuses a prebuilt toolchain (saves 30–50 min) |
| 🔄 **OTA** | `luci-app-ota`: check → download (SHA256 enforced) → `sysupgrade -T` pre-check → upgrade keeping settings |
| 📦 **Feeds** | Self-hosted **opkg** and **kmods** feeds, written into `distfeeds.list` on first boot |
| 🔐 **Signing** | Plugin index, kmods index and the firmware's built-in key all use the **same** EC P-256 key |
| 📚 **Docs** | Ten documents under `docs/`, from architecture to failure modes, commands are copy-paste ready |

## 📦 Download & install

1. Grab the latest image from [**Releases**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) or the [**mirror site**](https://ota.tatalvpai.vip/)
2. Verify, then write it to disk or a USB stick (EFI boot):

   ```sh
   sha256sum -c sha256sums.txt                              # verify first
   gunzip -c zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz \
     | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

   On Windows use balenaEtcher or Rufus (**DD/raw mode**, with the `.img` or a raw `.iso` copy).
   Virtual machines (PVE / ESXi) import the same combined image as a disk: see
   `skills/flash-firmware/VM.md`.

3. Boot it — LuCI at <http://10.0.0.1/>, SSH as `root` / `password`

   > Change the password right after the first login (`passwd`), or set `root_password` at build time.

4. If the disk is larger than the image: **System → DiskMan**, select the root partition, *Expand*, reboot

## 🔄 Online update (OTA)

The firmware ships [luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota), so no USB stick is needed:

- LuCI → **System → OTA Firmware Update**
- Compares `/etc/ota/build.json` against the entry in <https://ota.tatalvpai.vip/ota.json>
- SHA256 is verified after download and the image is pre-checked with `sysupgrade -T`
- Settings are kept by default

CLI equivalent:

```sh
ota info            # local info + last check result
ota check           # fetch the index and compare (watch matched_key / newer)
ota download        # background download
ota status          # JSON progress
ota apply --keep 1  # flash, keep settings
```

> Slow GitHub downloads? Change the accelerator under **OTA → Configuration** (default `gh-proxy.tatalvpai.vip`).

<details>
<summary><b>How OTA is wired</b></summary>

| Artifact | Produced by | Purpose |
| --- | --- | --- |
| `/etc/ota/build.json` | `build.sh` → `luci-app-ota/tools/embed_ota_meta.py` | device key, target, build time |
| `ota.json` (release asset) | [`gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | per-device entries |
| `ota.json` (site) | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) | what devices actually fetch |

Every successful build dispatches the site's `Update OTA index` workflow. The client picks the
candidate key with the **newest build_date**; see [`docs/ota.md`](docs/ota.md).

</details>

## 🧩 What's inside

| Area | Included |
| --- | --- |
| Proxy / routing | PassWall, PassWall2 (nftables TProxy), nikki (mihomo-meta), sing-box, Xray-core, shadowsocks-rust, SSR-libev, simple-obfs, v2ray-plugin, microsocks, ipt2socks, dns2socks, Haproxy, geoview |
| DNS | mosdns, smartdns, chinadns-ng, v2ray-geoip / geosite — split DNS works out of the box |
| Services | OpenList2, Lucky, frpc, ZeroTier, WireGuard, Samba4, SQM (CAKE), DDNS (Cloudflare / GoDaddy / FreeDNS), USB printer, AirConnect, qBittorrent |
| Storage | DiskMan, btrfs / XFS / exFAT / F2FS tools, parted, smartmontools, zram-swap |
| System | ttyd (no login prompt on the LAN), Argon and Brutal themes (Brutal by default), nano, yq, coreutils, Docker |
| Update | **luci-app-ota** + the `ota` CLI |

Chinese translations are compiled in for the main LuCI apps.

## 🛠 Build it yourself

1. Fork this repository
2. Edit [`25-config-musl-x86`](zerowrt/25-config-musl-x86) (platform), [`25-config-common`](zerowrt/25-config-common) (packages) or [`zerowrt/scripts/`](zerowrt/scripts)
3. **Actions → Build release → Run workflow**

| Input | Meaning |
| --- | --- |
| `device` | `x86_64` (the only target for now) |
| `version` | `release` (latest v25.12.x tag) or `snapshot-25.12` (track the branch) |
| `gcc_version` | `14` / `15` / `16` |
| `ccache` | enable ccache |
| `build_options` | default `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y` |
| `lan_addr` / `root_password` | default LAN address and root password |
| `release_tag` | empty → `X86_64` for release, `X86_64-snapshot` for snapshot |

A successful build publishes the firmware, uploads `kmod-snapshot`, then dispatches
[openwrt_core](https://github.com/MinimaxFlora/openwrt_core) and
[Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website).

Local build (Linux):

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

## 🔬 Inside the kernel

<details>
<summary><b>BBRv3 + LRNG + BTF: how the patches land</b></summary>

Same wiring as [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script): the patches live in
this repo and [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) drops them
into `target/linux/generic/` with `pushd` + `curl -Os`; the numeric prefix decides the order.

| Patch set | Lands in | Purpose |
| --- | --- | --- |
| `010-bbr3-0001…0020` | `backport-6.12/` | upgrades `net/ipv4/tcp_bbr.c` to **BBRv3** in place |
| `011-LRNG-0000…0029` | `hack-6.12/` | **LRNG** RNG; options written into `config-6.12` by `01` |
| `990-btf-…`, `991-skip-…` | `hack-6.12/` | silence BTF module warnings, skip the `struct module` size check |

All three are applied unconditionally. BBRv3 adds no new config symbol (the algorithm is still
called `bbr`); LRNG must live in `hack/` (patches `0026~0029` revert OpenWrt's own backport) and its
options must go into `config-6.12` — using `CONFIG_KERNEL_LRNG` duplicates the symbol, kconfig then
asks interactively and CI hangs.

</details>

<details>
<summary><b>clang kernel build (KERNEL_CLANG_LTO)</b></summary>

[`generic-25.12/0005`](zerowrt/patch/generic-25.12) adds `CONFIG_KERNEL_CC` and appends
`LD="ld.lld" LLVM=1 LLVM_IAS=1` when the value contains `clang`. `build.sh` then writes three lines:

```ini
CONFIG_KERNEL_CC="clang"          # "ccache clang" with ccache
CONFIG_EXTRA_OPTIMIZATION=""      # -falign-functions=32 is gcc only
# CONFIG_PACKAGE_kselftests-bpf is not set
```

Three packages that clang ends up compiling are patched too: `linux-atm`, `macremapper`, `netatop`
(patches under [`zerowrt/patch/clang/`](zerowrt/patch/clang)).

> Despite the name, this switches the kernel to clang/LLVM — kernel LTO itself is not enabled.

</details>

<details>
<summary><b>apk signing key (key.tar.gz)</b></summary>

[`zerowrt/patch/key.tar.gz`](zerowrt/patch/key.tar.gz) holds **this project's own** EC P-256 key:

| File | Purpose |
| --- | --- |
| `private-key.pem` | signs `packages.adb` via `apk mkndx --sign` |
| `public-key.pem` | installed into `/etc/apk/keys/` by `package/base-files` |
| `kmod-sign` | rebuilds and signs the kmods index |

`rules.mk` hardcodes `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem`, so extracting the tarball into the
source root plus `CONFIG_SIGNED_PACKAGES` is all it takes. **The plugin feed and the kmods feed share
this key.**

Rotate it with:

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ A private key in a public repo means anyone can sign packages your firmware trusts. Keep the repo
> private or move the tarball to a secret.

</details>

<details>
<summary><b>Toolchain cache / gcc 16 / packages that fail under clang</b></summary>

Prebuilt toolchains live in [openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches):

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

With `BUILD_FAST=y` the build tries the cache first (tag `openwrt-25.12`), saving 30–50 minutes, and
falls back to a full toolchain build if missing. Override with `ZEROWRT_TOOLCHAIN_URL`.

gcc 16 needs [`0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12);
after `make defconfig` the build verifies the requested version is really selected and fails early
otherwise.

`IGNORE_ERRORS="n m"` keeps a single package failure from aborting the build; `xtables-addons`,
`coova-chilli`, `rtl8812au-ct`, `rtl8852au`, `rtl8822cs` may be skipped under clang
(they are not in the image, the firmware itself is complete).

</details>

## 📚 Documentation

| Doc | Content |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **Start here (AI/newcomers)**: layout, build chain, hard constraints |
| [`docs/architecture.md`](docs/architecture.md) | What a build actually does, step by step |
| [`docs/build.md`](docs/build.md) | Every flag / env var, local build commands |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF patches, olddefconfig hook, clang kernel |
| [`docs/ota.md`](docs/ota.md) | Index schema, device-key matching, the whole OTA chain |
| [`docs/kmods.md`](docs/kmods.md) | The self-hosted kmods feed: vermagic, signing, release, sync |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | Cache repo, asset naming, ordering |
| [`docs/release.md`](docs/release.md) | Release assets, image naming, publish flow |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 fullcone / custom nft patch set |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | Known failure modes and their conclusions |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Workflow, commit style, three hard rules |
| [`SECURITY.md`](SECURITY.md) | Reporting + known risks (the public apk key) |

## 🤖 Agent skills

Two self-contained skills live in `skills/` — plain Markdown, no dependencies. Install them with the
[`skills`](https://github.com/vercel-labs/skills) CLI, no repository clone needed:

```sh
npx skills add MinimaxFlora/ZeroWrt -g                                  # list, then pick
npx skills add MinimaxFlora/ZeroWrt --skill zerowrt-user-guide -a claude-code
npx skills add MinimaxFlora/ZeroWrt --skill flash-firmware -a codex
```

| Skill | Covers | Entry |
| --- | --- | --- |
| **zerowrt-user-guide** | install, first boot, LuCI, OTA, packages, kmods, network, diagnostics | [`SKILL.md`](skills/zerowrt-user-guide/SKILL.md) |
| **flash-firmware** | writing a USB/disk image, OTA flashing, post-flash checks | [`SKILL.md`](skills/flash-firmware/SKILL.md) |

Prefer a manual copy? `git sparse-checkout set skills` then `cp -r skills/* ~/.claude/skills/`.
The flashing skill is safe by default: `--dry-run` first, checksums verified, `--yes` required to write.

## ❓ FAQ

<details><summary><b>EFI or legacy BIOS — which image do I need?</b></summary>

Both boot modes are published and the file name tells you which one to take:

| Boot mode | File | Notes |
| --- | --- | --- |
| UEFI | `zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz` | recommended, needs a GPT/ESP layout |
| Legacy BIOS | `zerowrt-25.12.6-x86-64-generic-squashfs-combined.img.gz` | older boards, CSM/Legacy enabled |

How to tell: if the firmware setup has "UEFI" and the disk is GPT, take the `-efi` image; if it only has
"Legacy"/"CSM", take the plain `combined` one. On a running Linux: `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`.

Two more axes:

* **squashfs vs ext4** — `squashfs` keeps the root filesystem read-only and sends changes to an overlay:
  it can be factory-reset (`firstboot`) and is the recommended default. `ext4` writes straight to the
  root partition (no reset, easier to poke at, but a bad write can break the system).
* **combined vs rootfs / kernel.bin** — `combined` is loader + kernel + rootfs, ready for dd/Etcher and
  for direct import into PVE / ESXi. `rootfs` and `kernel.bin` are for custom GRUB or PXE setups and are
  not bootable on their own.

Picking the wrong boot mode damages nothing, it simply will not boot — re-flash with the other file.
</details>

<details><summary><b>The disk is bigger than the image — how do I use the rest?</b></summary>

The image is written as-is, so a 256 GB SSD still shows the original small rootfs. Two ways to fix it:

1. **GUI** — System → DiskMan, select the root partition (`/dev/sda2` with the squashfs image), press
   *Expand*, confirm, reboot. Partition and filesystem grow in one step.
2. **CLI** —

   ```sh
   lsblk                  # find the root partition, usually /dev/sda2
   cfdisk /dev/sda        # resize sda2 to fill the disk, write, quit
   resize2fs /dev/sda2    # ext4; for f2fs use `mount -o remount,resize /dev/sda2`
   df -h /
   ```

   With a squashfs image the writable part is the **overlay**: expand the partition first, then grow the
   overlay filesystem (DiskMan does both).

Only need a few GB for containers? Leave it alone — the overlay grows into free space on demand.
</details>

<details><summary><b>OTA says "no firmware for this device in the index"</b></summary>

The index maps a *device key* to an image; the key your box reports is not in the list.

Where the key comes from: `/etc/ota/build.json` carries `device` (e.g. `x86_64`) plus the boot variant,
so x86 entries are `x86_64+efi` / `x86_64+bios`; routers use their profile name
(e.g. `ruijie_rg-x60-new`). The client builds a candidate list (`x86_64+efi`, `x86_64`,
`<board_name>+efi`, `generic+efi`, …) and picks the entry with the **newest build_date**.
"No firmware" means none of those keys exist.

How to fix:

1. Open **System → OTA Firmware Update** and note the *Device key* it prints.
2. Look it up in <https://ota.tatalvpai.vip/ota.json>.
3. Missing? Either wait — the index is regenerated a few minutes after every build — or set it by hand
   under **OTA → Configuration → Device**.
4. Still missing after a build? The site workflow did not run; check
   [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website/actions) for a failed run.

From the shell: `uci set ota.@ota[0].device='x86_64'; uci commit ota` then press *Retry*.
</details>

<details><summary><b>How do I add another device or target?</b></summary>

Only `x86_64` is wired up today, but the pieces are generic:

1. **Platform config** — copy `zerowrt/25-config-musl-x86` to `zerowrt/25-config-musl-<device>`, adjust
   `CONFIG_TARGET_*` (target / subtarget / device) and the image type.
2. **build.sh** — add a `case` branch that sets `target_dir` (`<target>/<subtarget>`) and the profile
   name, and add the device to `SUPPORTED_BOARDS`.
3. **Workflow** — add it to the `device` choice in `.github/workflows/build-release.yml`.
4. **OTA** — make sure `embed_ota_meta.py` writes the right `device` / `target`; the kmods archive step
   and the `default-settings` feed lines are currently hardcoded to `x86/64`
   (`25.12/targets/x86/64`), so they need the matching path and a rebuilt kmods tarball.

Everything else — OTA index, kmods release, site generator — just takes whatever target the build
produces.
</details>

<details><summary><b>How do I keep my settings during an upgrade?</b></summary>

OTA keeps them by default (`ota apply --keep 1`, or the "keep configuration" switch on the page). To
wipe them use `ota apply --keep 0`, which runs `sysupgrade -n`.

Manual flash: `sysupgrade -k` keeps, `sysupgrade -n` wipes. The backup covers `/etc/config` and anything
you added under `/etc`; `sysupgrade -b /tmp/backup.tar.gz` produces exactly the archive a re-flash restores.
</details>

<details><summary><b>How do I install extra packages?</b></summary>

The feeds are already written to `/etc/apk/repositories.d/distfeeds.list`:

```sh
apk update
apk add luci-app-xxx
```

Two self-hosted sources are appended on first boot — the plugin feed (<https://opkg.tatalvpai.vip/>) and
the kmods feed (<https://kmod.tatalvpai.vip/>), the latter keyed by the exact kernel version so `kmod-*`
always matches the running kernel. The public key already sits in `/etc/apk/keys/`, nothing to import.
</details>

<details><summary><b>How long does a build take, and why did a package fail?</b></summary>

A full build runs about 2.5–4 hours on a GitHub runner; with `BUILD_FAST=y` and a cached toolchain it is
shorter. `IGNORE_ERRORS="n m"` lets single package failures pass — mostly clang-only kmods such as
`rtl88*au`, `xtables-addons` — they are simply left out of the image. Full logs are uploaded as
the `*-logs` artifact of each run.
</details>

<details><summary><b>How do I reset to factory defaults?</b></summary>

`squashfs` images: `firstboot -y && reboot` (or System → Backup / Flash Firmware → *Perform reset*).
`ext4` images have no overlay to reset — re-flash the image instead.
</details>

<details><summary><b>Default password and LAN address</b></summary>

`10.0.0.1`, `root` / `password`. Change the password with `passwd` (or set `root_password` when
building); change the LAN address under Network → Interfaces → LAN, or
`uci set network.lan.ipaddr='192.168.1.1' && uci commit network && reboot`.
</details>

## 🙏 Acknowledgements

Every project below is really pulled in by this build — the list comes from scanning
`zerowrt/scripts/*` for the repositories they clone, plus the patch tree.

| Project | What it provides here |
| --- | --- |
| [openwrt/openwrt](https://github.com/openwrt/openwrt) + `luci` / `packages` / `routing` / `telephony` / `video` | the whole base tree and every upstream package |
| [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) | build-script layout, patch organisation, kmods packaging, the `key.tar.gz` idea |
| [sbwml](https://github.com/sbwml) (40+ repos) | PassWall collection (`openwrt_helloworld`), mosdns, openlist2, diskman, dockerman, golang/rust, kernel drivers, autocore |
| [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) | BBRv3 and LRNG patch set (6.12 series) |
| [Openwrt-Passwall/openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall) | PassWall / PassWall2 |
| [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | nikki (mihomo-meta) |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon theme |
| [eamonxg](https://github.com/eamonxg) | aurora / shadcn themes and their config app |
| [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky) | Lucky |
| [kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf) | vmlinux BTF |
| [anothaDev](https://github.com/anothaDev) · [itsmaiGe](https://github.com/itsmaiGe) · [NXN-MAX](https://github.com/NXN-MAX) · [zzsj0928](https://github.com/zzsj0928) · [mrjoechen](https://github.com/mrjoechen) | extra LuCI themes (vantage / 7dollar / Athena / liquid / carbon) |
| [UnblockNeteaseMusic](https://github.com/UnblockNeteaseMusic) · [timsaya](https://github.com/timsaya) | music unlock, Bandix |

## 📄 License

The build scripts in this repository are released under the **MIT License** — see [LICENSE](LICENSE).

```
Copyright (c) 2026 MinimaxFlora
```

Everything the build pulls in keeps its own license: OpenWrt and its official feeds are GPL-2.0,
and every third-party package or theme follows its upstream project (see the acknowledgements).
Flashing firmware always carries risk; these scripts come with no warranty of any kind.
