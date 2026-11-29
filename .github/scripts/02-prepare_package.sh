#!/bin/bash -e

# Golang 1.27
rm -rf feeds/packages/lang/golang
git clone --depth=1 -b 27.x https://github.com/sbwml/packages_lang_golang feeds/packages/lang/golang

# Rust
rm -rf feeds/packages/lang/rust
git clone --depth=1 https://github.com/sbwml/packages_lang_rust feeds/packages/lang/rust

# Node.js 预编译版（适配 OpenWrt 25.12）
rm -rf feeds/packages/lang/node
git clone --depth=1 -b packages-25.12 https://github.com/sbwml/feeds_packages_lang_node feeds/packages/lang/node

# 默认系统设置（适配 OpenWrt 25.12）
git clone --depth=1 -b openwrt-25.12 https://github.com/sbwml/default-settings package/new/default-settings

# 蓝牙支持
git clone --depth=1 https://github.com/sbwml/luci-app-bluetooth package/new/luci-app-bluetooth
git clone --depth=1 https://github.com/sbwml/package_new_bluez-alsa package/new/bluez-alsa

# Bandix 网络流量管理及 LuCI 管理界面
git clone --depth=1 https://github.com/timsaya/openwrt-bandix package/new/bandix
git clone --depth=1 https://github.com/timsaya/luci-app-bandix package/new/luci-app-bandix

# DiskMan 磁盘管理工具
git clone --depth=1 https://github.com/sbwml/luci-app-diskman package/new/diskman

# FileManager 文件管理器
rm -rf feeds/luci/applications/luci-app-filemanager
git clone --depth=1 https://github.com/sbwml/luci-app-filemanager package/new/luci-app-filemanager

# QuickFile 文件管理器
git clone --depth=1 https://github.com/sbwml/luci-app-quickfile package/new/quickfile

# AirPlay 2 无线音频投放
git clone --depth=1 https://github.com/sbwml/luci-app-airplay2 package/new/airplay2

# WebDAV 文件共享服务
git clone --depth=1 https://github.com/sbwml/luci-app-webdav package/new/luci-app-webdav

# DDNS：修复启动问题
sed -i '/boot()/,+2d' feeds/packages/net/ddns-scripts/files/etc/init.d/ddns

# NlbWmon：关闭错误日志输出
sed -i 's/stderr 1/stderr 0/g' feeds/packages/net/nlbwmon/files/nlbwmon.init

# frpc：关闭日志输出，增加启用开关，隐藏敏感 Token
sed -i 's/procd_set_param stdout $stdout/procd_set_param stdout 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/procd_set_param stderr $stderr/procd_set_param stderr 0/g' feeds/packages/net/frp/files/frpc.init
sed -i 's/stdout stderr //g' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout:bool/d;/stderr:bool/d' feeds/packages/net/frp/files/frpc.init
sed -i '/stdout/d;/stderr/d' feeds/packages/net/frp/files/frpc.config

# frpc：添加服务启用开关
sed -i 's/env conf_inc/env conf_inc enable/g' feeds/packages/net/frp/files/frpc.init
sed -i "s/'conf_inc:list(string)'/& \\\\/" feeds/packages/net/frp/files/frpc.init
sed -i "/conf_inc:list/a\\\t\t\'enable:bool:0\'" feeds/packages/net/frp/files/frpc.init
sed -i '/procd_open_instance/i\\t\[ "$enable" -ne 1 \] \&\& return 1\n' feeds/packages/net/frp/files/frpc.init

# LuCI：隐藏 Token，增加启用开关
curl -s $mirror/openwrt/patch/luci/applications/luci-app-frpc/001-luci-app-frpc-hide-token.patch | patch -p1
curl -s $mirror/openwrt/patch/luci/applications/luci-app-frpc/002-luci-app-frpc-add-enable-flag.patch | patch -p1

# natmap：关闭标准输出和错误日志
sed -i 's/log_stdout:bool:1/log_stdout:bool:0/g;s/log_stderr:bool:1/log_stderr:bool:0/g' feeds/packages/net/natmap/files/natmap.init

# LuCI natmap：添加默认 STUN 服务器列表
pushd feeds/luci
    curl -s $mirror/openwrt/patch/luci/applications/luci-app-natmap/0001-luci-app-natmap-add-default-STUN-server-lists.patch | patch -p1
popd

# Samba4：启用 SMB 多通道支持
sed -i '/workgroup/a \\n\t## enable multi-channel' feeds/packages/net/samba4/files/smb.conf.template
sed -i '/enable multi-channel/a \\tserver multi channel support = yes' feeds/packages/net/samba4/files/smb.conf.template

# Samba4：优化默认配置
sed -i 's/#aio read size = 0/aio read size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#aio write size = 0/aio write size = 0/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/invalid users = root/#invalid users = root/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/bind interfaces only = yes/bind interfaces only = no/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#create mask/create mask/g' feeds/packages/net/samba4/files/smb.conf.template
sed -i 's/#directory mask/directory mask/g' feeds/packages/net/samba4/files/smb.conf.template

# Samba4：统一文件和目录权限掩码
sed -i 's/0666/0644/g;s/0744/0755/g;s/0777/0755/g' feeds/luci/applications/luci-app-samba4/htdocs/luci-static/resources/view/samba4.js
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/samba.config
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/samba4/files/smb.conf.template

# ZeroTier：替换为 sbwml 维护版本
rm -rf feeds/packages/net/zerotier
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_zerotier feeds/packages/net/zerotier

# AirConnect：音频设备投放服务
git clone --depth=1 https://github.com/sbwml/luci-app-airconnect package/new/airconnect --depth=1

# Netkit-FTP：FTP 客户端工具
git clone --depth=1 https://github.com/sbwml/package_new_ftp package/new/ftp

# Nethogs：实时监控进程网络流量
git clone --depth=1 https://github.com/sbwml/package_new_nethogs package/new/nethogs

# 删除原有代理核心及地理数据包
rm -rf feeds/packages/net/{xray-core,v2ray-core,v2ray-geodata,sing-box}

# 添加自定义代理插件集合
git clone --depth=1 https://github.com/MinimaxFlora/Extra_plugins package/new/helloworld

# vmlinux-btf：添加内核 BTF 信息支持
git clone --depth=1 https://github.com/kenzok8/vmlinux-btf package/new/vmlinux-btf

# OpenList：文件列表管理服务
git clone --depth=1 https://github.com/sbwml/luci-app-openlist2 package/new/openlist

# Netdata：关闭 Syslog 日志输出
sed -i 's/syslog/none/g' feeds/packages/admin/netdata/files/netdata.conf

# qBittorrent：BT 下载管理工具
git clone --depth=1 https://github.com/sbwml/luci-app-qbittorrent package/new/qbittorrent

# UnblockNeteaseMusic：网易云音乐解锁
git clone --depth=1 https://github.com/UnblockNeteaseMusic/luci-app-unblockneteasemusic package/new/luci-app-unblockneteasemusic
sed -i 's/解除网易云音乐播放限制/网易云音乐解锁/g' package/new/luci-app-unblockneteasemusic/root/usr/share/luci/menu.d/luci-app-unblockneteasemusic.json

# LuCI 主题：Argon
git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon package/new/luci-theme-argon

# LuCI 主题：Brutal
git clone --depth 1 https://github.com/MinimaxFlora/luci-theme-brutal package/new/luci-theme-brutal

# LuCI 主题：Vantage
git clone --depth 1 https://github.com/anothaDev/luci-theme-vantage package/new/luci-theme-vantage

# LuCI 主题：7Dollar
git clone --depth 1 https://github.com/itsmaiGe/luci-theme-7dollar package/new/luci-theme-7dollar

# LuCI 主题：Aurora
git clone --depth 1 https://github.com/eamonxg/luci-theme-aurora package/new/luci-theme-aurora

# Aurora 主题配置插件
git clone --depth 1 https://github.com/eamonxg/luci-app-aurora-config package/new/luci-app-aurora-config

# LuCI 主题：Shadcn
git clone --depth 1 https://github.com/eamonxg/luci-theme-shadcn package/new/luci-theme-shadcn

# OpenWrt Athena 主题
git clone --depth 1 https://github.com/NXN-MAX/OpenWRT-Athena package/new/OpenWRT-Athena

# LuCI 主题：Liquid
git clone --depth 1 https://github.com/zzsj0928/luci-theme-liquid package/new/luci-theme-liquid

# LuCI 主题：Carbon
git clone --depth 1 https://github.com/mrjoechen/luci-theme-carbon package/new/luci-theme-carbon

# Lucky：内网穿透与网络服务管理工具
git clone --depth 1 https://github.com/gdy666/luci-app-lucky package/new/luci-app-lucky

# MosDNS：DNS 分流与防污染管理
git clone --depth 1 https://github.com/sbwml/luci-app-mosdns -b v5 package/new/mosdns

# OpenAppFilter：应用识别与上网行为管理
git clone --depth 1 -b main https://github.com/sbwml/OpenAppFilter --depth=1 package/new/OpenAppFilter

# LuCI OTA：固件在线升级管理
git clone --depth 1 https://github.com/MinimaxFlora/luci-app-ota package/new/luci-app-ota

# iperf3：启用循环展开编译优化
sed -i "s/D_GNU_SOURCE/D_GNU_SOURCE -funroll-loops/g" feeds/packages/net/iperf3/Makefile

# nlbwmon：将流量统计菜单移动到网络分类
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/root/usr/share/luci/menu.d/luci-app-nlbwmon.json
sed -i 's/services/network/g' feeds/luci/applications/luci-app-nlbwmon/htdocs/luci-static/resources/view/nlbw/config.js

# MentoHUST：锐捷认证客户端
git clone --depth 1 https://github.com/sbwml/luci-app-mentohust package/new/mentohust

# 自定义软件包：替换 CoreMark 并添加个人软件包集合
rm -rf feeds/packages/utils/coremark
git clone --depth=1 https://github.com/sbwml/openwrt_pkgs package/new/custom

# 删除阿里云 DDNS 插件
rm -rf package/new/custom/{ddns-scripts-aliyun,otahelper,luci-app-ota}

# luci-compat：修复上下移动按钮翻译
sed -i 's/<%:Up%>/<%:Move up%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm
sed -i 's/<%:Down%>/<%:Move down%>/g' feeds/luci/modules/luci-compat/luasrc/view/cbi/tblsection.htm

# frpc/frps：统一中文名称大小写
sed -i 's,frp 服务器,Frp 服务器,g' feeds/luci/applications/luci-app-frps/po/zh_Hans/frps.po
sed -i 's,frp 客户端,Frp 客户端,g' feeds/luci/applications/luci-app-frpc/po/zh_Hans/frpc.po

# TCP Brutal：添加 TCP Brutal 拥塞控制算法
git clone --depth=1 https://github.com/sbwml/package_kernel_tcp-brutal package/kernel/tcp-brutal

# Watchcat：清空默认配置文件
true > feeds/packages/utils/watchcat/files/watchcat.config
