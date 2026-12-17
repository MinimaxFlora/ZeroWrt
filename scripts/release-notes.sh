#!/usr/bin/env bash
set -euo pipefail

# Usage: release-notes.sh <openwrt-version> <sha256-file>
# Emits the release body in the house template (see docs/release.md).
version="${1:?version required}"
sums="${2:?sha256 file required}"

cat <<EOF
## ✨ ZeroWrt v${version} 更新内容

### 🆕 固件信息

- 基于 OpenWrt **${version}** 官方 ImageBuilder 构建，含 x86-64（generic）与 rockchip-armv8（NanoPi R2S/R4S/R5S，R76S 仅 25.12）
- 默认管理地址：\`10.0.0.1\`，用户名 \`root\`，密码 \`password\`
- Web 服务：nginx + LuCI，主题：Argon
- 第三方软件包来自签名源 opkg.tatalvpai.vip 与 package.tatalvpai.vip，公钥已预置

### 📦 内置软件包

HomeProxy、Nikki、MosDNS、AdGuard Home、QuickFile、DiskMan、Socat、RamFree、ttyd、autocore 及对应中文语言包，完整清单见随附的 manifest 文件。

### 🔐 SHA256

\`\`\`
$(cat "${sums}")
\`\`\`

### 📌 历史版本

- 历史固件见 [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases) 列表，tag 与 OpenWrt 版本一一对应（v${version} 即 OpenWrt ${version}）。
EOF
