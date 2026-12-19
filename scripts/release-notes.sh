#!/usr/bin/env bash
set -euo pipefail

# Usage: release-notes.sh <openwrt-version> <sha256-file>
version="${1:?version required}"
sums="${2:?sha256 file required}"

cat <<EOF
## ✨ ZeroWrt v${version} 更新内容

### 🆕 固件信息

- 基于 OpenWrt **${version}** 官方 ImageBuilder 构建，含 x86-64（generic）与 rockchip-armv8（NanoPi R2S/R4S/R5S，R76S 仅 25.12）
- 默认管理地址：\`10.0.0.1\`，用户名 \`root\`，密码 \`password\`
- Web 服务：nginx + LuCI，主题：Argon
- 第三方软件包来自签名源 opkg.tatalvpai.vip、package.tatalvpai.vip 与 docker.tatalvpai.vip，公钥已预置

### 📦 内置软件包

| 类别 | 软件包 |
| --- | --- |
| 代理与 DNS | DAE Universe、HomeProxy、Nikki、MosDNS、AdGuard Home |
| 网络与服务 | DDNS（Cloudflare/DNSPod，25.12 另含阿里云）、NATMap、Samba4、UPnP、Watchcat、WOL、FRPC、EQoS、SQM、ZeroTier、Socat、AirConnect、OTA 在线更新、AP Modem、RTP2HTTPD、WebDAV、VLMCSd、WireGuard 协议 |
| 容器 | Dockerman、Docker、dockerd、containerd、runc（docker 源版本） |
| 系统与文件 | bash 登录 shell（bash-completion、GNU coreutils、nano）、RamFree、QuickFile、DiskMan、NLBWMon、NetSpeedTest、Commands、ttyd、autocore、speedtest-cli、vmlinux-btf、zram-swap、ethtool、qrencode、usbmuxd |
| 驱动 | F2FS、USB 网卡（RNDIS/iPhone tethering/CDC-Ether）、BBR（rockchip）/ BBRv3（x86-64）及 x86-64 网卡/显卡驱动（Intel、Realtek、Mellanox、VMware） |

以上 LuCI 应用均带简体中文语言包，完整清单见随附的 manifest 文件。在线更新：LuCI「OTA」页面已默认配置索引地址，可直接检查并升级新固件。

### 🔐 SHA256

\`\`\`
$(cat "${sums}")
\`\`\`

### 📌 历史版本

- 历史固件见 [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases) 列表，tag 与 OpenWrt 版本一一对应（v${version} 即 OpenWrt ${version}）。
EOF
