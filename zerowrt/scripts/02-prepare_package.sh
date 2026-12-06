#!/bin/bash -e
#
# 02-prepare_package.sh
# Packages: language runtimes, common plugins, themes, custom packages
#

# ---------------------------------------------------------------------------
# Language runtimes
# ---------------------------------------------------------------------------
# Golang 1.27
rm -rf feeds/packages/lang/golang
git clone --depth=1 -b 27.x https://github.com/sbwml/packages_lang_golang feeds/packages/lang/golang

# Rust
rm -rf feeds/packages/lang/rust
git clone --depth=1 https://github.com/sbwml/packages_lang_rust feeds/packages/lang/rust

# Node.js prebuilt (adapted for OpenWrt 25.12)
rm -rf feeds/packages/lang/node
git clone --depth=1 -b packages-25.12 https://github.com/sbwml/feeds_packages_lang_node feeds/packages/lang/node

# Default system settings (our own default-settings, OTA URL points at tatalvpai.vip)
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/default-settings package/new/default-settings

# ---------------------------------------------------------------------------
# System / storage / services
# ---------------------------------------------------------------------------
# Bluetooth support
git clone --depth=1 https://github.com/sbwml/luci-app-bluetooth package/new/luci-app-bluetooth
git clone --depth=1 https://github.com/sbwml/package_new_bluez-alsa package/new/bluez-alsa

# Bandix network traffic manager
git clone --depth=1 https://github.com/timsaya/openwrt-bandix package/new/bandix
git clone --depth=1 https://github.com/timsaya/luci-app-bandix package/new/luci-app-bandix

# DiskMan disk manager
git clone --depth=1 https://github.com/sbwml/luci-app-diskman package/new/diskman

# FileManager / QuickFile file manager
rm -rf feeds/luci/applications/luci-app-filemanager
git clone --depth=1 https://github.com/sbwml/luci-app-filemanager package/new/luci-app-filemanager
git clone --depth=1 https://github.com/sbwml/luci-app-quickfile package/new/quickfile

# AirPlay 2 wireless audio streaming
git clone --depth=1 https://github.com/sbwml/luci-app-airplay2 package/new/airplay2

# WebDAV file sharing
git clone --depth=1 https://github.com/sbwml/luci-app-webdav package/new/luci-app-webdav

# AirConnect audio streaming
git clone --depth=1 https://github.com/sbwml/luci-app-airconnect package/new/airconnect

# Netkit-FTP / Nethogs
git clone --depth=1 https://github.com/sbwml/package_new_ftp package/new/ftp
git clone --depth=1 https://github.com/sbwml/package_new_nethogs package/new/nethogs

# OpenList file listing
git clone --depth=1 https://github.com/sbwml/luci-app-openlist2 package/new/openlist

# qBittorrent
git clone --depth=1 https://github.com/sbwml/luci-app-qbittorrent package/new/qbittorrent

# Lucky reverse proxy tunneling
git clone --depth 1 https://github.com/gdy666/luci-app-lucky package/new/luci-app-lucky

# MentoHUST Ruijie authentication
git clone --depth 1 https://github.com/sbwml/luci-app-mentohust package/new/mentohust

# OpenAppFilter application detection
git clone --depth=1 -b main https://github.com/sbwml/OpenAppFilter package/new/OpenAppFilter

# ZeroTier (sbwml maintained build)
rm -rf feeds/packages/net/zerotier
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_zerotier feeds/packages/net/zerotier

# vmlinux-btf: kernel BTF info
git clone --depth=1 https://github.com/kenzok8/vmlinux-btf package/new/vmlinux-btf

# ---------------------------------------------------------------------------
# Proxy / DNS
# ---------------------------------------------------------------------------
# Remove the stock proxy cores and geo data packages
rm -rf feeds/packages/net/{adguardhome,xray-core,v2ray-core,v2ray-geodata,sing-box}

# Custom proxy plugin set (PassWall / PassWall2 and friends)
git clone --depth=1 https://github.com/MinimaxFlora/openwrt_helloworld package/new/helloworld

# MosDNS
git clone --depth 1 -b v5 https://github.com/sbwml/luci-app-mosdns package/new/mosdns

# AdguardHome JS 版本
rm -rf feeds/luci/applications/luci-app-adguardhome
git clone --depth=1 https://github.com/MinimaxFlora/luci-app-adguardhome package/new/luci-app-adguardhome

# UnblockNeteaseMusic
git clone --depth=1 https://github.com/UnblockNeteaseMusic/luci-app-unblockneteasemusic package/new/luci-app-unblockneteasemusic
sed -i 's/解除网易云音乐播放限制/网易云音乐解锁/g' package/new/luci-app-unblockneteasemusic/root/usr/share/luci/menu.d/luci-app-unblockneteasemusic.json

# ---------------------------------------------------------------------------
# Themes
# ---------------------------------------------------------------------------
git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon package/new/luci-theme-argon
git clone --depth 1 https://github.com/MinimaxFlora/luci-theme-brutal package/new/luci-theme-brutal
git clone --depth 1 https://github.com/anothaDev/luci-theme-vantage package/new/luci-theme-vantage
git clone --depth 1 https://github.com/itsmaiGe/luci-theme-7dollar package/new/luci-theme-7dollar
git clone --depth 1 https://github.com/eamonxg/luci-theme-aurora package/new/luci-theme-aurora
git clone --depth 1 https://github.com/eamonxg/luci-app-aurora-config package/new/luci-app-aurora-config
git clone --depth 1 https://github.com/eamonxg/luci-theme-shadcn package/new/luci-theme-shadcn
git clone --depth 1 https://github.com/NXN-MAX/OpenWRT-Athena package/new/OpenWRT-Athena
git clone --depth 1 https://github.com/zzsj0928/luci-theme-liquid package/new/luci-theme-liquid
git clone --depth 1 https://github.com/mrjoechen/luci-theme-carbon package/new/luci-theme-carbon

# ---------------------------------------------------------------------------
# OTA / custom packages
# ---------------------------------------------------------------------------
# LuCI OTA: online firmware upgrade
git clone --depth 1 https://github.com/MinimaxFlora/luci-app-ota package/new/luci-app-ota

# Custom package set (coremark and friends)
rm -rf feeds/packages/utils/coremark
git clone --depth=1 https://github.com/sbwml/openwrt_pkgs package/new/custom

# Remove unneeded plugins (OTA uses the MinimaxFlora build above)
rm -rf package/new/custom/ddns-scripts-aliyun package/new/custom/otahelper package/new/custom/luci-app-ota package/new/custom/luci-app-adguardhome

# ---------------------------------------------------------------------------
# Misc fixes
# ---------------------------------------------------------------------------
# DDNS: startup issue
sed -i '/boot()/,+2d' feeds/packages/net/ddns-scripts/files/etc/init.d/ddns

# NlbWmon: disable error logging
sed -i 's/stderr 1/stderr 0/g' feeds/packages/net/nlbwmon/files/nlbwmon.init

# frpc: disable log output, add an enable switch
sed -i 's/procd_set_param stdout $stdout/procd_set_param stdout 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/procd_set_param stderr $stderr/procd_set_param stderr 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/stdout stderr //g' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout:bool/d;/stderr:bool/d' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout/d;/stderr/d' feeds/packages/net/frp/files/frpc.config

# frpc: enable switch
sed -i 's/env conf_inc/env conf_inc enable/g' feeds/packages/net/frp/files/frpc.init
sed -i "s/'conf_inc:list(string)'/& \\\\/" feeds/packages/net/frp/files/frpc.init
sed -i "/conf_inc:list/a\\\t\t\'enable:bool:0\'" feeds/packages/net/frp/files/frpc.init
sed -i '/procd_open_instance/i\\t\[ "$enable" -ne 1 \] \&\& return 1\n' feeds/packages/net/frp/files/frpc.init

# LuCI frpc: hide the token, add an enable switch
curl -fsS "$mirror/zerowrt/patch/frpc/001-luci-app-frpc-hide-token.patch" | patch -p1
curl -fsS "$mirror/zerowrt/patch/frpc/002-luci-app-frpc-add-enable-flag.patch" | patch -p1

# natmap: disable logging
sed -i 's/log_stdout:bool:1/log_stdout:bool:0/g;s/log_stderr:bool:1/log_stderr:bool:0/g' feeds/packages/net/natmap/files/natmap.init

# LuCI natmap: default STUN servers
pushd feeds/luci
    curl -fsS "$mirror/zerowrt/patch/natmap/0001-luci-app-natmap-add-default-STUN-server-lists.patch" | patch -p1
popd

# Samba4: SMB multichannel + default config
sed -i '/workgroup/a \\n\t## enable multi-channel' feeds/packages/net/samba4/files/smb.conf.template
sed -i '/enable multi-channel/a \\tserver multi channel support = yes' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#aio read size = 0/aio read size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#aio write size = 0/aio write size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/invalid users = root/#invalid users = root/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/bind interfaces only = yes/bind interfaces only = no/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#create mask/create mask/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#directory mask/directory mask/g' feeds/packages/net/samba4/files/smb.conf.template

# Samba4: unify permission masks
sed -i 's/0666/0644/g;s/0744/0755/g;s/0777/0755/g' feeds/luci/applications/luci-app-samba4/htdocs/luci-static/resources/view/samba4.js
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/samba.config
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/smb.conf.template

# Netdata: disable syslog
sed -i 's/syslog/none/g' feeds/packages/admin/netdata/files/netdata.conf

# iperf3: loop unrolling
sed -i "s/D_GNU_SOURCE/D_GNU_SOURCE -funroll-loops/g" feeds/packages/net/iperf3/Makefile

# nlbwmon: move the menu under network
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/root/usr/share/luci/menu.d/luci-app-nlbwmon.json
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/htdocs/luci-static/resources/view/nlbw/config.js

# luci-compat: fix the move up/down button translation
sed -i 's/<%:Up%>/<%:Move up%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm
sed -i 's/<%:Down%>/<%:Move down%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm

# frpc/frps: unify the case of the Chinese names
sed -i 's,frp 服务器,Frp 服务器,g' feeds/luci/applications/luci-app-frps/po/zh_Hans/frps.po
sed -i 's,frp 客户端,Frp 客户端,g' feeds/luci/applications/luci-app-frpc/po/zh_Hans/frpc.po

# Watchcat: empty the default config
true > feeds/packages/utils/watchcat/files/watchcat.config

# luci-app-sqm (our own repo, content from git.cooluc.com/sbwml/luci-app-sqm)
rm -rf feeds/luci/applications/luci-app-sqm
git clone --depth=1 https://github.com/MinimaxFlora/luci-app-sqm \
    feeds/luci/applications/luci-app-sqm

# sqm-scripts: use the r4s Makefile (drops the +ip +iptables +iptables-mod-ipopt deps)
# that way the image has no /usr/sbin/iptables and the LuCI status page keeps only the "NFtables firewall" tab
curl -fsS "$mirror/zerowrt/patch/sqm-scripts/Makefile" \
    > feeds/packages/net/sqm-scripts/Makefile \
    || echo "  note: sqm-scripts Makefile download failed"

