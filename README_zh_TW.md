<div align="center">

<p align="center">
  <img src="assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 24.10 + 25.12 · x86-64 + rockchip · nginx + Argon · 簽名軟體源</b><br>
  由 GitHub Actions 基於官方 ImageBuilder 全自動建置的 <b>ZeroWrt</b> 韌體。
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

[简体中文](README_zh.md) · 繁體中文 · [English](README.md) · [日本語](README_ja.md) · [한국어](README_ko.md)

[**下載**](https://github.com/MinimaxFlora/ZeroWrt/releases) · [**建置**](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml) · [**package 源**](https://package.tatalvpai.vip/) · [**helloworld 源**](https://opkg.tatalvpai.vip/) · [**文件**](docs/README.md)

</div>

---

**ZeroWrt** 負責建置 **ZeroWrt** 韌體：面向 x86-64 與 rockchip（NanoPi R2S/R4S/R5S，R76S 僅 25.12）的開箱即刷 OpenWrt 映像檔，全部由 GitHub Actions 基於官方 ImageBuilder 建置。每個發布 tag 與所基於的 OpenWrt 版本一一對應——`v25.12.6` 即 OpenWrt 25.12.6。

## ✨ 特性

|  |  |
| --- | --- |
| 🔄 **自動偵測版本** | 工作流程每天偵測 OpenWrt 24.10.x 與 25.12.x 最新小版本，有新版才建置 |
| 📦 **官方 ImageBuilder** | 使用 [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 基於官方 tarball 建置並校驗 sha256，無 Docker、無完整原始碼編譯 |
| 🌐 **簽名軟體源** | 第三方軟體包來自簽名源 [openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld) 與 [openwrt_package](https://github.com/MinimaxFlora/openwrt_package)，共享簽名公鑰已預置 |
| 🧾 **內容可驗證** | `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` 中任一軟體包不在韌體 manifest 中，建置直接失敗 |
| 🏷️ **發布可追溯** | tag 與 release 按 OpenWrt 版本命名，附 SHA256 校驗與完整軟體包清單 |
| 🔄 **OTA 線上更新** | 內建 luci-app-ota，更新索引位址已預設配置（ota.tatalvpai.vip），LuCI 內直接檢查升級 |

## ⬇️ 下載與刷機

從 [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases) 下載最新映像檔，先用 `sha256sums.txt` 校驗，再刷入與裝置對應的映像檔——x86-64：`*-squashfs-combined.img.gz`（BIOS）或 `*-squashfs-combined-efi.img.gz`（UEFI）；NanoPi：與板子對應的 `rockchip-armv8-friendlyarm_nanopi-*` 映像檔（R76S 僅 25.12）。

## ⚙️ 預設設定

|  |  |
| --- | --- |
| 管理地址 | `10.0.0.1` |
| 使用者名稱 / 密碼 | `root` / `password`——**首次登入後請立即修改** |
| Web 服務 / 主題 | nginx + LuCI，Argon 主題 |
| Rootfs 大小 | 1024 MB |
| 目標平台 | x86-64（generic）、rockchip-armv8（NanoPi R2S/R4S/R5S；R76S 僅 25.12） |

## 📦 內建軟體包

完整清單在 [`config/24-config-common`](config/24-config-common) / [`config/25-config-common`](config/25-config-common) + 對應的 `config/<24|25>-config-musl-<x86_64|rockchip>`，每次建置都會與 manifest 逐項斷言：

| 類別 | 套件 |
| --- | --- |
| **核心與 Web** | `dnsmasq-full` · `luci-compat` · `ip-full` · `kmod-tun` · `kmod-inet-diag` · `kmod-nft-tproxy` · `kmod-nft-socket` · `openssh-sftp-server` · `apk-openssl` · `libustream-openssl` · `luci-nginx` · `luci-theme-argon` · `luci-app-argon-config` |
| **LuCI 應用** | `luci-app-ttyd` · `luci-app-homeproxy` · `luci-app-nikki` · `luci-app-mosdns` · `luci-app-socat` · `luci-app-ramfree` · `luci-app-quickfile` · `luci-app-diskman` · `luci-app-adguardhome` · `luci-app-dockerman` · `luci-app-nlbwmon` · `luci-app-ddns` · `luci-app-natmap` · `luci-app-samba4` · `luci-app-upnp` · `luci-app-watchcat` · `luci-app-wol` · `luci-app-frpc` · `luci-app-eqos` · `luci-app-sqm` · `luci-app-zerotier` · `luci-app-netspeedtest` · `luci-app-daeuniverse` · `luci-app-airconnect` · `luci-app-ota` · `luci-app-ap-modem` · `luci-app-rtp2httpd` · `luci-app-webdav` · `luci-app-vlmcsd` · `luci-app-commands` |
| **DDNS** | `ddns-scripts` · `ddns-scripts-services` · `ddns-scripts-cloudflare` · `ddns-scripts-dnspod` · `ddns-scripts-aliyun`（僅 25.12） |
| **系統與工具** | `speedtest-cli` · `vmlinux-btf` · `zram-swap` · `ethtool` · `qrencode` · `usbmuxd` · `rtp2httpd` · `vlmcsd` |
| **驅動與協議** | `kmod-fs-f2fs` · `luci-proto-wireguard` · `ppp` · `ppp-mod-pppoe` · `luci-proto-ppp` · `kmod-usb-net-rndis` · `kmod-usb-net-ipheth` · `kmod-usb-net-cdc-ether` |
| **平台** | `autocore-x86`（僅 x86-64） · `autocore-arm`（僅 rockchip） · `kmod-tcp-bbr`（僅 rockchip，x86-64 用 BBRv3） · `kmod-tcp-bbr3`（僅 x86-64） · `kmod-hwmon-pwmfan`（僅 rockchip） |
| **x86-64 驅動** | `kmod-igc` · `kmod-igb` · `kmod-e1000e` · `kmod-i40e` · `kmod-iavf` · `kmod-ixgbe` · `kmod-ixgbevf` · `kmod-r8169` · `kmod-r8125` · `kmod-usb-net-rtl8152` · `r8152-firmware` · `kmod-mlx4-core` · `kmod-mlx5-core` · `kmod-vmxnet3` · `kmod-drm-i915` · `i915-firmware-dmc` |
| **簡體中文漢化** | `luci-i18n-ttyd-zh-cn` · `luci-i18n-base-zh-cn` · `luci-i18n-firewall-zh-cn` · `luci-i18n-package-manager-zh-cn` · `luci-i18n-argon-config-zh-cn` · `luci-i18n-homeproxy-zh-cn` · `luci-i18n-nikki-zh-cn` · `luci-i18n-mosdns-zh-cn` · `luci-i18n-socat-zh-cn` · `luci-i18n-ramfree-zh-cn` · `luci-i18n-quickfile-zh-cn` · `luci-i18n-diskman-zh-cn` · `luci-i18n-adguardhome-zh-cn` · `luci-i18n-dockerman-zh-cn` · `luci-i18n-nlbwmon-zh-cn` · `luci-i18n-ddns-zh-cn` · `luci-i18n-natmap-zh-cn` · `luci-i18n-samba4-zh-cn` · `luci-i18n-upnp-zh-cn` · `luci-i18n-watchcat-zh-cn` · `luci-i18n-wol-zh-cn` · `luci-i18n-frpc-zh-cn` · `luci-i18n-eqos-zh-cn` · `luci-i18n-netspeedtest-zh-cn` · `luci-i18n-commands-zh-cn` · `luci-i18n-daeuniverse-zh-cn` · `luci-i18n-airconnect-zh-cn` · `luci-i18n-ota-zh-cn` · `luci-i18n-ap-modem-zh-cn` · `luci-i18n-rtp2httpd-zh-cn` · `luci-i18n-webdav-zh-cn` · `luci-i18n-vlmcsd-zh-cn` |

## 🔨 自行建置

Fork 本倉庫後執行 **Actions → Build ZeroWrt firmware → Run workflow**；手動執行會自動重建並重新發布目前版本：已有的同版本 release 和 tag 會被自動刪除後重新建立，無需勾選任何選項。修改軟體包請編輯 `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>`——每個軟體包必須存在於其所在設定對應的系列與架構的官方源或兩個簽名源目錄中。

## 🧩 運作方式

1. `scripts/detect-version.sh` 從 downloads.openwrt.org 解析最新 24.10.x 與 25.12.x。
2. 定時與推送觸發時，若 release `v<版本>` 已存在則跳過該版本；手動執行則始終重建並重新發布。
3. [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 按軟體包清單、LAN IP `10.0.0.1` 與預設密碼（僅嵌入雜湊）建置韌體。
4. `scripts/assert-manifest.sh` 斷言每個預期軟體包都在 manifest 中。
5. 映像檔重新命名為 `zerowrt-<版本>-…`，產生校驗後以 tag + release `v<版本>` 發布。

## 📚 文件

Agent/貢獻者文件位於 [`docs/`](docs/README.md)——先讀 [`docs/ai-quickstart.md`](docs/ai-quickstart.md)。

## ❓ 常見問題

**為什麼沒有新 release？**

上游自上次建置後還沒在任一系列發布新的小版本，每日偵測會直接跳過。

**能改 IP 或密碼嗎？**

可以——在 fork 中改 `.github/workflows/build.yml` 的 `lan_ip` / `root_password`，或刷機後在路由器上修改。

**軟體包來自哪裡？**

官方 OpenWrt 源加兩個自建簽名源；網域與簽名公鑰已寫入韌體，刷機後套件管理器（24.10 為 `opkg`，25.12 為 `apk`）可繼續使用。

## 🙏 致謝

基於 [OpenWrt](https://openwrt.org)、[gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 與上述軟體源建置，感謝所有上游作者。

## 📄 授權

本倉庫的建置腳本以 **MIT 授權**發布——見 [LICENSE](LICENSE)。

```
Copyright (c) 2026 MinimaxFlora
```

建置引入的一切內容保留其各自的授權：OpenWrt 及其官方來源為 GPL-2.0，
每個第三方套件或主題遵循其上游專案（見致謝）。
刷機始終有風險；這些腳本不提供任何形式的擔保。
