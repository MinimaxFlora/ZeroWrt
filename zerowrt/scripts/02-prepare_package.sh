#!/bin/bash -e
#
# 02-prepare_package.sh
# 软件包: 语言运行时、常用插件、主题、自定义包
#

# ---------------------------------------------------------------------------
# 语言运行时
# ---------------------------------------------------------------------------
# Golang 1.27
rm -rf feeds/packages/lang/golang
git clone --depth=1 -b 27.x https://github.com/sbwml/packages_lang_golang feeds/packages/lang/golang

# Rust
rm -rf feeds/packages/lang/rust
git clone --depth=1 https://github.com/sbwml/packages_lang_rust feeds/packages/lang/rust

# Node.js 预编译版 (适配 OpenWrt 25.12)
rm -rf feeds/packages/lang/node
git clone --depth=1 -b packages-25.12 https://github.com/sbwml/feeds_packages_lang_node feeds/packages/lang/node

# 默认系统设置 (我们自己的 default-settings, OTA 地址指向 tatalvpai.vip)
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/default-settings package/new/default-settings

# ---------------------------------------------------------------------------
# 系统 / 存储 / 服务
# ---------------------------------------------------------------------------
# 蓝牙支持
git clone --depth=1 https://github.com/sbwml/luci-app-bluetooth package/new/luci-app-bluetooth
git clone --depth=1 https://github.com/sbwml/package_new_bluez-alsa package/new/bluez-alsa

# Bandix 网络流量管理
git clone --depth=1 https://github.com/timsaya/openwrt-bandix package/new/bandix
git clone --depth=1 https://github.com/timsaya/luci-app-bandix package/new/luci-app-bandix

# DiskMan 磁盘管理
git clone --depth=1 https://github.com/sbwml/luci-app-diskman package/new/diskman

# FileManager / QuickFile 文件管理
rm -rf feeds/luci/applications/luci-app-filemanager
git clone --depth=1 https://github.com/sbwml/luci-app-filemanager package/new/luci-app-filemanager
git clone --depth=1 https://github.com/sbwml/luci-app-quickfile package/new/quickfile

# AirPlay 2 无线音频投放
git clone --depth=1 https://github.com/sbwml/luci-app-airplay2 package/new/airplay2

# WebDAV 文件共享
git clone --depth=1 https://github.com/sbwml/luci-app-webdav package/new/luci-app-webdav

# AirConnect 音频投放
git clone --depth=1 https://github.com/sbwml/luci-app-airconnect package/new/airconnect

# Netkit-FTP / Nethogs
git clone --depth=1 https://github.com/sbwml/package_new_ftp package/new/ftp
git clone --depth=1 https://github.com/sbwml/package_new_nethogs package/new/nethogs

# OpenList 文件列表
git clone --depth=1 https://github.com/sbwml/luci-app-openlist2 package/new/openlist

# qBittorrent
git clone --depth=1 https://github.com/sbwml/luci-app-qbittorrent package/new/qbittorrent

# Lucky 内网穿透
git clone --depth 1 https://github.com/gdy666/luci-app-lucky package/new/luci-app-lucky

# MentoHUST 锐捷认证
git clone --depth 1 https://github.com/sbwml/luci-app-mentohust package/new/mentohust

# OpenAppFilter 应用识别
git clone --depth=1 -b main https://github.com/sbwml/OpenAppFilter package/new/OpenAppFilter

# ZeroTier (sbwml 维护版本)
rm -rf feeds/packages/net/zerotier
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_zerotier feeds/packages/net/zerotier

# AdguardHome JS 版本
rm -rf feeds/luci/applications/luci-app-adguardhome
git clone --depth=1 https://github.com/MinimaxFlora/luci-app-adguardhome package/new/luci-app-adguardhome

# vmlinux-btf: 内核 BTF 信息
git clone --depth=1 https://github.com/kenzok8/vmlinux-btf package/new/vmlinux-btf

# ---------------------------------------------------------------------------
# 代理 / DNS
# ---------------------------------------------------------------------------
# 删除原有代理核心及地理数据包
rm -rf feeds/packages/net/{xray-core,v2ray-core,v2ray-geodata,sing-box}

# 自定义代理插件集合 (PassWall / PassWall2 等)
git clone --depth=1 https://github.com/MinimaxFlora/openwrt_helloworld package/new/helloworld

# Nikki (mihomo-meta) 透明代理, 对应 .config 里的 luci-app-nikki
git clone --depth=1 https://github.com/nikkinikki-org/OpenWrt-nikki package/new/OpenWrt-nikki
rm -rf package/new/OpenWrt-nikki/mihomo-alpha

# MosDNS
git clone --depth 1 -b v5 https://github.com/sbwml/luci-app-mosdns package/new/mosdns

# UnblockNeteaseMusic
git clone --depth=1 https://github.com/UnblockNeteaseMusic/luci-app-unblockneteasemusic package/new/luci-app-unblockneteasemusic
sed -i 's/解除网易云音乐播放限制/网易云音乐解锁/g' package/new/luci-app-unblockneteasemusic/root/usr/share/luci/menu.d/luci-app-unblockneteasemusic.json

# ---------------------------------------------------------------------------
# 主题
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
# OTA / 自定义包
# ---------------------------------------------------------------------------
# LuCI OTA: 固件在线升级
git clone --depth 1 https://github.com/MinimaxFlora/luci-app-ota package/new/luci-app-ota

# 自定义软件包集合 (coremark 等)
rm -rf feeds/packages/utils/coremark
git clone --depth=1 https://github.com/sbwml/openwrt_pkgs package/new/custom

# 删除不需要的插件 (OTA 使用上面的 MinimaxFlora 版本)
rm -rf package/new/custom/ddns-scripts-aliyun package/new/custom/otahelper package/new/custom/luci-app-ota package/new/luci-app-adguardhome

# ---------------------------------------------------------------------------
# 杂项修补
# ---------------------------------------------------------------------------
# DDNS: 启动问题
sed -i '/boot()/,+2d' feeds/packages/net/ddns-scripts/files/etc/init.d/ddns

# NlbWmon: 关闭错误日志
sed -i 's/stderr 1/stderr 0/g' feeds/packages/net/nlbwmon/files/nlbwmon.init

# frpc: 关闭日志输出, 增加启用开关
sed -i 's/procd_set_param stdout $stdout/procd_set_param stdout 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/procd_set_param stderr $stderr/procd_set_param stderr 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/stdout stderr //g' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout:bool/d;/stderr:bool/d' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout/d;/stderr/d' feeds/packages/net/frp/files/frpc.config

# frpc: 启用开关
sed -i 's/env conf_inc/env conf_inc enable/g' feeds/packages/net/frp/files/frpc.init
sed -i "s/'conf_inc:list(string)'/& \\\\/" feeds/packages/net/frp/files/frpc.init
sed -i "/conf_inc:list/a\\\t\t\'enable:bool:0\'" feeds/packages/net/frp/files/frpc.init
sed -i '/procd_open_instance/i\\t\[ "$enable" -ne 1 \] \&\& return 1\n' feeds/packages/net/frp/files/frpc.init

# LuCI frpc: 隐藏 Token, 增加启用开关
curl -fsS "$mirror/zerowrt/patch/frpc/001-luci-app-frpc-hide-token.patch" | patch -p1
curl -fsS "$mirror/zerowrt/patch/frpc/002-luci-app-frpc-add-enable-flag.patch" | patch -p1

# natmap: 关闭日志
sed -i 's/log_stdout:bool:1/log_stdout:bool:0/g;s/log_stderr:bool:1/log_stderr:bool:0/g' feeds/packages/net/natmap/files/natmap.init

# LuCI natmap: 默认 STUN 服务器
pushd feeds/luci
    curl -fsS "$mirror/zerowrt/patch/natmap/0001-luci-app-natmap-add-default-STUN-server-lists.patch" | patch -p1
popd

# Samba4: SMB 多通道 + 默认配置
sed -i '/workgroup/a \\n\t## enable multi-channel' feeds/packages/net/samba4/files/smb.conf.template
sed -i '/enable multi-channel/a \\tserver multi channel support = yes' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#aio read size = 0/aio read size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#aio write size = 0/aio write size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/invalid users = root/#invalid users = root/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/bind interfaces only = yes/bind interfaces only = no/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#create mask/create mask/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#directory mask/directory mask/g' feeds/packages/net/samba4/files/smb.conf.template

# Samba4: 统一权限掩码
sed -i 's/0666/0644/g;s/0744/0755/g;s/0777/0755/g' feeds/luci/applications/luci-app-samba4/htdocs/luci-static/resources/view/samba4.js
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/samba.config
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/smb.conf.template

# Netdata: 关闭 syslog
sed -i 's/syslog/none/g' feeds/packages/admin/netdata/files/netdata.conf

# iperf3: 循环展开
sed -i "s/D_GNU_SOURCE/D_GNU_SOURCE -funroll-loops/g" feeds/packages/net/iperf3/Makefile

# nlbwmon: 菜单归类到网络
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/root/usr/share/luci/menu.d/luci-app-nlbwmon.json
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/htdocs/luci-static/resources/view/nlbw/config.js

# luci-compat: 修复上下移动按钮翻译
sed -i 's/<%:Up%>/<%:Move up%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm
sed -i 's/<%:Down%>/<%:Move down%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm

# frpc/frps: 统一中文名称大小写
sed -i 's,frp 服务器,Frp 服务器,g' feeds/luci/applications/luci-app-frps/po/zh_Hans/frps.po
sed -i 's,frp 客户端,Frp 客户端,g' feeds/luci/applications/luci-app-frpc/po/zh_Hans/frpc.po

# Watchcat: 清空默认配置
true > feeds/packages/utils/watchcat/files/watchcat.config

# luci-app-sqm（用我们自己的仓库, 内容来自 git.cooluc.com/sbwml/luci-app-sqm）
rm -rf feeds/luci/applications/luci-app-sqm
git clone --depth=1 https://github.com/MinimaxFlora/luci-app-sqm \
    feeds/luci/applications/luci-app-sqm

# sqm-scripts: 用 r4s 的 Makefile（去掉 +ip +iptables +iptables-mod-ipopt 依赖）
# 这样镜像里不会再有 /usr/sbin/iptables，LuCI 状态页就只剩「NFtables 防火墙」一个 tab
curl -fsS "$mirror/zerowrt/patch/sqm-scripts/Makefile" \
    > feeds/packages/net/sqm-scripts/Makefile \
    || echo "  note: sqm-scripts Makefile 下载失败"

