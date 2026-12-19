<div align="center">

<p align="center">
  <img src="assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 24.10 + 25.12 · x86-64 + rockchip · nginx + Argon · 签名软件源</b><br>
  由 GitHub Actions 基于官方 ImageBuilder 全自动构建的 <b>ZeroWrt</b> 固件。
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

简体中文 · [繁體中文](README_zh_TW.md) · [English](README.md) · [日本語](README_ja.md) · [한국어](README_ko.md)

[**下载**](https://github.com/MinimaxFlora/ZeroWrt/releases) · [**构建**](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml) · [**package 源**](https://package.tatalvpai.vip/) · [**helloworld 源**](https://opkg.tatalvpai.vip/) · [**文档**](docs/README.md)

</div>

---

**ZeroWrt** 负责构建 **ZeroWrt** 固件：面向 x86-64 与 rockchip（NanoPi R2S/R4S/R5S，R76S 仅 25.12）的开箱即刷 OpenWrt 镜像，全部由 GitHub Actions 基于官方 ImageBuilder 构建。每个发布 tag 与所基于的 OpenWrt 版本一一对应——`v25.12.6` 即 OpenWrt 25.12.6。

## ✨ 特性

|  |  |
| --- | --- |
| 🔄 **自动检测版本** | 工作流每天检测 OpenWrt 24.10.x 与 25.12.x 最新小版本，有新版才构建 |
| 📦 **官方 ImageBuilder** | 使用 [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 基于官方 tarball 构建并校验 sha256，无 Docker、无完整源码编译 |
| 🌐 **签名软件源** | 第三方软件包来自签名源 [openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld) 与 [openwrt_package](https://github.com/MinimaxFlora/openwrt_package)，共享签名公钥已预置 |
| 🧾 **内容可验证** | `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` 中任一软件包不在固件 manifest 中，构建直接失败 |
| 🏷️ **发布可追溯** | tag 与 release 按 OpenWrt 版本命名，附 SHA256 校验与完整软件包清单 |
| 🔄 **OTA 在线更新** | 内置 luci-app-ota，更新索引地址已默认配置（ota.tatalvpai.vip），LuCI 内直接检查升级 |

## ⬇️ 下载与刷机

从 [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases) 下载最新镜像，先用 `sha256sums.txt` 校验，再刷入与设备对应的镜像——x86-64：`*-squashfs-combined.img.gz`（BIOS）或 `*-squashfs-combined-efi.img.gz`（UEFI）；NanoPi：与板子对应的 `rockchip-armv8-friendlyarm_nanopi-*` 镜像（R76S 仅 25.12）。

## ⚙️ 默认设置

|  |  |
| --- | --- |
| 管理地址 | `10.0.0.1` |
| 用户名 / 密码 | `root` / `password`——**首次登录后请立即修改** |
| Web 服务 / 主题 | nginx + LuCI，Argon 主题 |
| Rootfs 大小 | 1024 MB |
| 目标平台 | x86-64（generic）、rockchip-armv8（NanoPi R2S/R4S/R5S；R76S 仅 25.12） |

## 📦 内置软件包

完整清单在 [`config/24-config-common`](config/24-config-common) / [`config/25-config-common`](config/25-config-common) + 对应的 `config/<24|25>-config-musl-<x86_64|rockchip>`，每次构建都会与 manifest 逐项断言：

| 类别 | 软件包 |
| --- | --- |
| **核心与 Web** | `dnsmasq-full` · `luci-compat` · `ip-full` · `kmod-tun` · `kmod-inet-diag` · `kmod-nft-tproxy` · `kmod-nft-socket` · `openssh-sftp-server` · `apk-openssl` · `libustream-openssl` · `luci-nginx` · `luci-theme-argon` · `luci-app-argon-config` |
| **LuCI 应用** | `luci-app-ttyd` · `luci-app-homeproxy` · `luci-app-nikki` · `luci-app-mosdns` · `luci-app-socat` · `luci-app-ramfree` · `luci-app-quickfile` · `luci-app-diskman` · `luci-app-adguardhome` · `luci-app-dockerman` · `luci-app-nlbwmon` · `luci-app-ddns` · `luci-app-natmap` · `luci-app-samba4` · `luci-app-upnp` · `luci-app-watchcat` · `luci-app-wol` · `luci-app-frpc` · `luci-app-eqos` · `luci-app-sqm` · `luci-app-zerotier` · `luci-app-netspeedtest` · `luci-app-daeuniverse` · `luci-app-airconnect` · `luci-app-ota` · `luci-app-ap-modem` · `luci-app-rtp2httpd` · `luci-app-webdav` · `luci-app-vlmcsd` · `luci-app-commands` |
| **DDNS** | `ddns-scripts` · `ddns-scripts-services` · `ddns-scripts-cloudflare` · `ddns-scripts-dnspod` · `ddns-scripts-aliyun`（仅 25.12） |
| **系统与工具** | `speedtest-cli` · `vmlinux-btf` · `zram-swap` · `ethtool` · `qrencode` · `usbmuxd` · `rtp2httpd` · `vlmcsd` |
| **驱动与协议** | `kmod-fs-f2fs` · `luci-proto-wireguard` · `ppp` · `ppp-mod-pppoe` · `luci-proto-ppp` · `kmod-usb-net-rndis` · `kmod-usb-net-ipheth` · `kmod-usb-net-cdc-ether` |
| **平台** | `autocore-x86`（仅 x86-64） · `autocore-arm`（仅 rockchip） · `kmod-tcp-bbr`（仅 rockchip，x86-64 用 BBRv3） · `kmod-tcp-bbr3`（仅 x86-64） · `kmod-hwmon-pwmfan`（仅 rockchip） |
| **x86-64 驱动** | `kmod-igc` · `kmod-igb` · `kmod-e1000e` · `kmod-i40e` · `kmod-iavf` · `kmod-ixgbe` · `kmod-ixgbevf` · `kmod-r8169` · `kmod-r8125` · `kmod-usb-net-rtl8152` · `r8152-firmware` · `kmod-mlx4-core` · `kmod-mlx5-core` · `kmod-vmxnet3` · `kmod-drm-i915` · `i915-firmware-dmc` |
| **简体中文汉化** | `luci-i18n-ttyd-zh-cn` · `luci-i18n-base-zh-cn` · `luci-i18n-firewall-zh-cn` · `luci-i18n-package-manager-zh-cn` · `luci-i18n-argon-config-zh-cn` · `luci-i18n-homeproxy-zh-cn` · `luci-i18n-nikki-zh-cn` · `luci-i18n-mosdns-zh-cn` · `luci-i18n-socat-zh-cn` · `luci-i18n-ramfree-zh-cn` · `luci-i18n-quickfile-zh-cn` · `luci-i18n-diskman-zh-cn` · `luci-i18n-adguardhome-zh-cn` · `luci-i18n-dockerman-zh-cn` · `luci-i18n-nlbwmon-zh-cn` · `luci-i18n-ddns-zh-cn` · `luci-i18n-natmap-zh-cn` · `luci-i18n-samba4-zh-cn` · `luci-i18n-upnp-zh-cn` · `luci-i18n-watchcat-zh-cn` · `luci-i18n-wol-zh-cn` · `luci-i18n-frpc-zh-cn` · `luci-i18n-eqos-zh-cn` · `luci-i18n-netspeedtest-zh-cn` · `luci-i18n-commands-zh-cn` · `luci-i18n-daeuniverse-zh-cn` · `luci-i18n-airconnect-zh-cn` · `luci-i18n-ota-zh-cn` · `luci-i18n-ap-modem-zh-cn` · `luci-i18n-rtp2httpd-zh-cn` · `luci-i18n-webdav-zh-cn` · `luci-i18n-vlmcsd-zh-cn` |

## 🔨 自行构建

Fork 本仓库后运行 **Actions → Build ZeroWrt firmware → Run workflow**；手动运行会自动重建并重新发布当前版本：已有的同版本 release 和 tag 会被自动删除后重新创建，无需勾选任何选项。修改软件包请编辑 `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>`——每个软件包必须存在于其所在配置对应的系列与架构的官方源或两个签名源目录中。

## 🧩 工作原理

1. `scripts/detect-version.sh` 从 downloads.openwrt.org 解析最新 24.10.x 与 25.12.x。
2. 定时与推送触发时，若 release `v<版本>` 已存在则跳过该版本；手动运行则始终重建并重新发布。
3. [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 按软件包清单、LAN IP `10.0.0.1` 与默认密码（仅嵌入哈希）构建固件。
4. `scripts/assert-manifest.sh` 断言每个预期软件包都在 manifest 中。
5. 镜像重命名为 `zerowrt-<版本>-…`，生成校验后以 tag + release `v<版本>` 发布。

## 📚 文档

Agent/贡献者文档位于 [`docs/`](docs/README.md)——先读 [`docs/ai-quickstart.md`](docs/ai-quickstart.md)。

## ❓ 常见问题

**为什么没有新 release？**

上游自上次构建后还没在任一系列发布新的小版本，每日检测会直接跳过。

**能改 IP 或密码吗？**

可以——在 fork 中改 `.github/workflows/build.yml` 的 `lan_ip` / `root_password`，或刷机后在路由器上修改。

**软件包来自哪里？**

官方 OpenWrt 源加两个自建签名源；域名与签名公钥已写入固件，刷机后包管理器（24.10 为 `opkg`，25.12 为 `apk`）可继续使用。

## 🙏 致谢

基于 [OpenWrt](https://openwrt.org)、[gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) 与上述软件源构建，感谢所有上游作者。

## 📄 许可证

本仓库的构建脚本以 **MIT 许可证**发布——见 [LICENSE](LICENSE)。

```
Copyright (c) 2026 MinimaxFlora
```

构建引入的一切内容保留其各自的许可证：OpenWrt 及其官方源为 GPL-2.0，
每个第三方软件包或主题遵循其上游项目（见致谢）。
刷机始终有风险；这些脚本不提供任何形式的担保。
