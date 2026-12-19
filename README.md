<div align="center">

<p align="center">
  <img src="assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 24.10 + 25.12 · x86-64 + rockchip · nginx + Argon · signed package feeds</b><br>
  Fully automated <b>ZeroWrt</b> firmware built by GitHub Actions from the official ImageBuilder.
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml)
[![QC](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/qc.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/qc.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[![OpenWrt](https://img.shields.io/badge/OpenWrt-24.10%20%2B%2025.12-00A98F?logo=openwrt&logoColor=white)](#)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%2B%20rockchip-informational)](#)
[![Builder](https://img.shields.io/badge/builder-ImageBuilder-informational)](https://github.com/MinimaxFlora/gh-action-imagebuilder)
[![Feeds](https://img.shields.io/badge/feeds-signed-brightgreen)](https://package.tatalvpai.vip/)

[简体中文](README_zh.md) · [繁體中文](README_zh_TW.md) · English · [日本語](README_ja.md) · [한국어](README_ko.md)

[**Download**](https://github.com/MinimaxFlora/ZeroWrt/releases) · [**Build**](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml) · [**Package feed**](https://package.tatalvpai.vip/) · [**helloworld feed**](https://opkg.tatalvpai.vip/) · [**Docs**](docs/README.md)

</div>

---

**ZeroWrt** is ready-to-flash OpenWrt firmware for x86-64 and rockchip (NanoPi R2S/R4S/R5S, plus R76S on 25.12), produced entirely by GitHub Actions from the official ImageBuilder. Every release tag mirrors the OpenWrt version it was built from — `v25.12.6` is OpenWrt 25.12.6.

## ✨ Highlights

|  |  |
| --- | --- |
| 🔄 **Auto version detection** | The workflow detects the latest OpenWrt 24.10.x and 25.12.x point releases daily and builds only when a new one appears |
| 📦 **Official ImageBuilder** | Built with [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) from the official tarball, sha256-verified — no Docker, no full source compile |
| 🌐 **Signed package feeds** | Third-party packages come from the signed [openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld) and [openwrt_package](https://github.com/MinimaxFlora/openwrt_package) feeds; the shared signing key is pre-installed |
| 🧾 **Verified contents** | The build fails unless every package in `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` is present in the firmware manifest |
| 🏷️ **Traceable releases** | Tag and release are named after the OpenWrt version, with SHA256 sums and the full package manifest attached |
| 🔄 **Online OTA updates** | Built-in luci-app-ota with the update index preconfigured (ota.tatalvpai.vip); check and upgrade from LuCI |

## ⬇️ Download & flash

Grab the latest image from [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases), verify it against `sha256sums.txt`, then flash the image for your device — x86-64: `*-squashfs-combined.img.gz` (BIOS) or `*-squashfs-combined-efi.img.gz` (UEFI); NanoPi: the `rockchip-armv8-friendlyarm_nanopi-*` image matching your board (R76S is 25.12 only).

## ⚙️ Defaults

|  |  |
| --- | --- |
| Management address | `10.0.0.1` |
| Username / password | `root` / `password` — **change it right after first login** |
| Web server / theme | nginx + LuCI, Argon theme |
| Rootfs size | 1024 MB |
| Target | x86-64 (generic), rockchip-armv8 (NanoPi R2S/R4S/R5S; R76S on 25.12 only) |

## 📦 Included packages

The full expected set lives in [`config/24-config-common`](config/24-config-common) / [`config/25-config-common`](config/25-config-common) + the matching `config/<24|25>-config-musl-<x86_64|rockchip>` and is asserted against the manifest on every build:

| Category | Packages |
| --- | --- |
| **Core & web** | `dnsmasq-full` · `luci-compat` · `ip-full` · `kmod-tun` · `kmod-inet-diag` · `kmod-nft-tproxy` · `kmod-nft-socket` · `openssh-sftp-server` · `apk-openssl` · `libustream-openssl` · `luci-nginx` · `luci-theme-argon` · `luci-app-argon-config` |
| **LuCI apps** | `luci-app-ttyd` · `luci-app-homeproxy` · `luci-app-nikki` · `luci-app-mosdns` · `luci-app-socat` · `luci-app-ramfree` · `luci-app-quickfile` · `luci-app-diskman` · `luci-app-adguardhome` · `luci-app-dockerman` · `luci-app-nlbwmon` · `luci-app-ddns` · `luci-app-natmap` · `luci-app-samba4` · `luci-app-upnp` · `luci-app-watchcat` · `luci-app-wol` · `luci-app-frpc` · `luci-app-eqos` · `luci-app-sqm` · `luci-app-zerotier` · `luci-app-netspeedtest` · `luci-app-daeuniverse` · `luci-app-airconnect` · `luci-app-ota` · `luci-app-ap-modem` · `luci-app-rtp2httpd` · `luci-app-webdav` · `luci-app-vlmcsd` · `luci-app-commands` |
| **DDNS** | `ddns-scripts` · `ddns-scripts-services` · `ddns-scripts-cloudflare` · `ddns-scripts-dnspod` · `ddns-scripts-aliyun` (25.12 only) |
| **System & tools** | `speedtest-cli` · `vmlinux-btf` · `zram-swap` · `ethtool` · `qrencode` · `usbmuxd` · `rtp2httpd` · `vlmcsd` |
| **Drivers & protocols** | `kmod-fs-f2fs` · `luci-proto-wireguard` · `ppp` · `ppp-mod-pppoe` · `luci-proto-ppp` · `kmod-usb-net-rndis` · `kmod-usb-net-ipheth` · `kmod-usb-net-cdc-ether` |
| **Platform** | `autocore-x86` (x86-64 only) · `autocore-arm` (rockchip only) · `kmod-tcp-bbr` (rockchip only, x86-64 uses BBRv3) · `kmod-tcp-bbr3` (x86-64 only) · `kmod-hwmon-pwmfan` (rockchip only) |
| **x86-64 drivers** | `kmod-igc` · `kmod-igb` · `kmod-e1000e` · `kmod-i40e` · `kmod-iavf` · `kmod-ixgbe` · `kmod-ixgbevf` · `kmod-r8169` · `kmod-r8125` · `kmod-usb-net-rtl8152` · `r8152-firmware` · `kmod-mlx4-core` · `kmod-mlx5-core` · `kmod-vmxnet3` · `kmod-drm-i915` · `i915-firmware-dmc` |
| **Simplified Chinese i18n** | `luci-i18n-ttyd-zh-cn` · `luci-i18n-base-zh-cn` · `luci-i18n-firewall-zh-cn` · `luci-i18n-package-manager-zh-cn` · `luci-i18n-argon-config-zh-cn` · `luci-i18n-homeproxy-zh-cn` · `luci-i18n-nikki-zh-cn` · `luci-i18n-mosdns-zh-cn` · `luci-i18n-socat-zh-cn` · `luci-i18n-ramfree-zh-cn` · `luci-i18n-quickfile-zh-cn` · `luci-i18n-diskman-zh-cn` · `luci-i18n-adguardhome-zh-cn` · `luci-i18n-dockerman-zh-cn` · `luci-i18n-nlbwmon-zh-cn` · `luci-i18n-ddns-zh-cn` · `luci-i18n-natmap-zh-cn` · `luci-i18n-samba4-zh-cn` · `luci-i18n-upnp-zh-cn` · `luci-i18n-watchcat-zh-cn` · `luci-i18n-wol-zh-cn` · `luci-i18n-frpc-zh-cn` · `luci-i18n-eqos-zh-cn` · `luci-i18n-netspeedtest-zh-cn` · `luci-i18n-commands-zh-cn` · `luci-i18n-daeuniverse-zh-cn` · `luci-i18n-airconnect-zh-cn` · `luci-i18n-ota-zh-cn` · `luci-i18n-ap-modem-zh-cn` · `luci-i18n-rtp2httpd-zh-cn` · `luci-i18n-webdav-zh-cn` · `luci-i18n-vlmcsd-zh-cn` |

## 🔨 Build it yourself

Fork the repository and run **Actions → Build ZeroWrt firmware → Run workflow**. A manual run always rebuilds and re-releases the current version: any existing release and tag for it are deleted and recreated automatically. To change the package set, edit `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` — each package must exist in the official feed or the three signed feeds for the series and architecture whose config includes it.

## 🧩 How it works

1. `scripts/detect-version.sh` resolves the latest 24.10.x and 25.12.x releases from downloads.openwrt.org.
2. Scheduled and push runs skip a version whose release `v<version>` already exists; a manual run always rebuilds and re-releases it.
3. [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) builds the firmware with the package list, LAN IP `10.0.0.1` and the default password (embedded as a hash only).
4. `scripts/assert-manifest.sh` verifies every expected package is in the manifest.
5. Images are renamed to `zerowrt-<version>-…`, checksummed, and published as tag + release `v<version>`.

## 📚 Documentation

Agent/contributor docs live in [`docs/`](docs/README.md) — start with [`docs/ai-quickstart.md`](docs/ai-quickstart.md).

## ❓ FAQ

**Why is there no new release?**

Upstream has not shipped a new point release in either series since the last build; the daily check is a no-op until then.

**Can I change the IP or password?**

Yes — edit `lan_ip` / `root_password` in `.github/workflows/build.yml` in your fork, or change them on the router after flashing.

**Where do packages come from?**

Official OpenWrt feed plus the three signed self-hosted feeds; their domains and signing key are baked into the firmware so the package manager (`opkg` on 24.10, `apk` on 25.12) keeps working after flashing.

## 🙏 Acknowledgements

Built on [OpenWrt](https://openwrt.org), [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder), and the package feeds above. Thanks to all upstream authors.

## 📄 License

The build scripts in this repository are released under the **MIT License** — see [LICENSE](LICENSE).

```
Copyright (c) 2026 MinimaxFlora
```

Everything the build pulls in keeps its own license: OpenWrt and its official feeds are GPL-2.0,
and every third-party package or theme follows its upstream project (see the acknowledgements).
Flashing firmware always carries risk; these scripts come with no warranty of any kind.
