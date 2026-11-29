#!/bin/bash -e

# 优化 LTO 并行编译
sed -i 's/-flto=auto/-flto=jobserver/g' include/package.mk

# 禁用 attr 的 Mold 链接器
sed -i '/PKG_BUILD_PARALLEL/aPKG_BUILD_FLAGS:=no-mold' feeds/packages/utils/attr/Makefile

# 关闭 CPU 安全缓解措施
sed -i 's/noinitrd/noinitrd mitigations=off/g' target/linux/x86/image/grub-efi.cfg

# 修改默认 LAN IP 地址为 10.0.0.1
sed -i "s/192.168.1.1/10.0.0.1/g" package/base-files/files/bin/config_generate

# 修改系统默认名称为 ZeroWrt
sed -i "s/OpenWrt/ZeroWrt/g" package/base-files/files/bin/config_generate

# 设置默认 root 密码为 password
default_password=$(openssl passwd -5 password)
sed -i "s|^root:[^:]*:|root:${default_password}:|" package/base-files/files/etc/shadow

# 将 LuCI 默认 Web 服务由 uhttpd 替换为 Nginx
sed -i 's/+uhttpd /+luci-nginx /g' feeds/luci/collections/luci/Makefile
sed -i 's/+uhttpd-mod-ubus //' feeds/luci/collections/luci/Makefile

# 修改 LuCI Light Web 服务依赖
sed -i 's/+uhttpd /+luci-nginx /g' feeds/luci/collections/luci-light/Makefile

# 修改 LuCI SSL 版本依赖
sed -i "s/+luci /+luci-nginx /g" feeds/luci/collections/luci-ssl-openssl/Makefile
sed -i "s/+luci /+luci-nginx /g" feeds/luci/collections/luci-ssl/Makefile

# 将 WireGuard 安装器的 Web 服务依赖替换为 Nginx
sed -i 's/+uhttpd +uhttpd-mod-ubus /+luci-nginx /g' feeds/packages/net/wg-installer/Makefile

# 移除 LuCI Light 中的 uhttpd-mod-ubus 依赖
sed -i '/uhttpd-mod-ubus/d' feeds/luci/collections/luci-light/Makefile

# 修正 LuCI Nginx 依赖配置
sed -i 's/+luci-nginx \\$/+luci-nginx/' feeds/luci/collections/luci-light/Makefile

# 替换 Realtek 有线网卡驱动（R8168、R8125、R8126、R8127、R8152、R8101）
rm -rf package/kernel/{r8168,r8101,r8125,r8126,r8127}
git clone --depth=1 https://github.com/sbwml/package_kernel_r8168 package/kernel/r8168
git clone --depth=1 https://github.com/sbwml/package_kernel_r8152 package/kernel/r8152
git clone --depth=1 https://github.com/sbwml/package_kernel_r8101 package/kernel/r8101
git clone --depth=1 https://github.com/sbwml/package_kernel_r8125 package/kernel/r8125
git clone --depth=1 https://github.com/sbwml/package_kernel_r8126 package/kernel/r8126
git clone --depth=1 https://github.com/sbwml/package_kernel_r8127 package/kernel/r8127

# 添加 Realtek 无线网卡驱动（RTL8822CS、RTL8852AU）
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8822cs package/kernel/rtl8822cs
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8852au package/kernel/rtl8852au

# 为 libubox 添加 -O2 编译优化选项
sed -i '/TARGET_CFLAGS/ s/$/ -O2/' package/libs/libubox/Makefile

# 启用 OpenSSL KTLS 并指定随机数设备
sed -i "/-openwrt/iOPENSSL_OPTIONS += enable-ktls '-DDEVRANDOM=\"\\\\\"/dev/urandom\\\\\"\"\'\n" package/libs/openssl/Makefile

# 启用 OpenSSL LTO 编译优化
sed -i "s/ no-lto//g" package/libs/openssl/Makefile

# 添加 Fat LTO 对象文件支持
sed -i "/TARGET_CFLAGS +=/ s/\$/ -ffat-lto-objects/" package/libs/openssl/Makefile

# nghttp3：HTTP/3 协议库
rm -rf feeds/packages/libs/nghttp3
git clone --depth=1 https://github.com/sbwml/package_libs_nghttp3 package/libs/nghttp3

# ngtcp2：QUIC 协议库
rm -rf feeds/packages/libs/ngtcp2
git clone --depth=1 https://github.com/sbwml/package_libs_ngtcp2 package/libs/ngtcp2

# curl：启用 HTTP/3，修复 Passwall time_pretransfer 检测
rm -rf feeds/packages/net/curl
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_curl feeds/packages/net/curl

# 替换 Docker 管理界面及核心组件
rm -rf feeds/luci/applications/luci-app-dockerman
git clone --depth=1 -b openwrt-25.12 https://github.com/sbwml/luci-app-dockerman feeds/luci/applications/luci-app-dockerman

# 替换 Docker 核心组件
rm -rf feeds/packages/utils/{docker,dockerd,containerd,runc}
git clone --depth=1 https://github.com/sbwml/packages_utils_docker feeds/packages/utils/docker
git clone --depth=1 https://github.com/sbwml/packages_utils_dockerd feeds/packages/utils/dockerd
git clone --depth=1 https://github.com/sbwml/packages_utils_containerd feeds/packages/utils/containerd
git clone --depth=1 https://github.com/sbwml/packages_utils_runc feeds/packages/utils/runc

# 将 ttyd 菜单移动到 LuCI 系统分类
sed -i 's/services/system/g' feeds/luci/applications/luci-app-ttyd/root/usr/share/luci/menu.d/luci-app-ttyd.json

# 设置 ttyd 菜单排序位置
sed -i '3 a\\t\t"order": 50,' feeds/luci/applications/luci-app-ttyd/root/usr/share/luci/menu.d/luci-app-ttyd.json

# 禁用 ttyd 服务标准输出日志
sed -i 's/procd_set_param stdout 1/procd_set_param stdout 0/g' feeds/packages/utils/ttyd/files/ttyd.init

# 禁用 ttyd 服务错误输出日志
sed -i 's/procd_set_param stderr 1/procd_set_param stderr 0/g' feeds/packages/utils/ttyd/files/ttyd.init

# Nginx - 更新至最新版本
rm -rf feeds/packages/net/nginx
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/feeds_packages_net_nginx feeds/packages/net/nginx

# 禁用 Nginx 服务标准输出和错误输出日志
sed -i 's/procd_set_param stdout 1/procd_set_param stdout 0/g;s/procd_set_param stderr 1/procd_set_param stderr 0/g' feeds/packages/net/nginx/files/nginx.init

# Nginx - 优化 Ubus 配置
sed -i 's/ubus_parallel_req 2/ubus_parallel_req 6/g' feeds/packages/net/nginx/files-luci-support/60_nginx-luci-support
sed -i '/ubus_parallel_req/a\        ubus_script_timeout 300;' feeds/packages/net/nginx/files-luci-support/60_nginx-luci-support

# Nginx - 更新 LuCI 配置模板
curl -s $mirror/openwrt/nginx/luci.locations > feeds/packages/net/nginx/files-luci-support/luci.locations
curl -s $mirror/openwrt/nginx/uci.conf.template > feeds/packages/net/nginx-util/files/uci.conf.template

# Nginx-util - 移除重复配置模板安装项
sed -i '/\/etc\/nginx\/uci.conf.template/d' feeds/packages/net/nginx-util/Makefile

# uWSGI - 修复 CGI 超时
sed -i '$a cgi-timeout = 600' feeds/packages/net/uwsgi/files-luci-support/luci-*.ini
sed -i '/limit-as/c\limit-as = 5000' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini

# 禁用 uWSGI 错误日志输出
sed -i "s/procd_set_param stderr 1/procd_set_param stderr 0/g" feeds/packages/net/uwsgi/files/uwsgi.init

# uWSGI - 优化 WebUI 性能
sed -i 's/threads = 1/threads = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/processes = 3/processes = 4/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/cheaper = 1/cheaper = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/cheaper-initial = 1/cheaper-initial = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini

# rpcd - 延长 RPC 请求超时时间
sed -i 's/option timeout 30/option timeout 60/g' package/system/rpcd/files/rpcd.config
sed -i 's#20) \* 1000#60) \* 1000#g' feeds/luci/modules/luci-base/htdocs/luci-static/resources/rpc.js

# 移除 LuCI 描述中的多余换行
sed -i '/<br \/>/d' feeds/luci/modules/luci-compat/luasrc/view/cbi/full_valuefooter.htm

# profile
sed -i 's#\\u@\\h:\\w\\\$#\\[\\e[32;1m\\][\\u@\\h\\[\\e[0m\\] \\[\\033[01;34m\\]\\W\\[\\033[00m\\]\\[\\e[32;1m\\]]\\[\\e[0m\\]\\\$#g' package/base-files/files/etc/profile
sed -ri 's/(export PATH=")[^"]*/\1%PATH%:\/opt\/bin:\/opt\/sbin:\/opt\/usr\/bin:\/opt\/usr\/sbin/' package/base-files/files/etc/profile
sed -i '/ENV/i\export TERM=xterm-color' package/base-files/files/etc/profile

# bash
sed -i 's#ash#bash#g' package/base-files/files/etc/passwd
sed -i '\#export ENV=/etc/shinit#a export HISTCONTROL=ignoredups' package/base-files/files/etc/profile
mkdir -p files/root
curl -so files/root/.bash_profile $mirror/openwrt/files/root/.bash_profile
curl -so files/root/.bashrc $mirror/openwrt/files/root/.bashrc

# 移除 BusyBox 的 profile.d 配置
sed -i '/profile\.d/d' package/utils/busybox/Makefile

# NTP - 替换默认时间同步服务器为国内服务
sed -i 's/0.openwrt.pool.ntp.org/ntp1.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/1.openwrt.pool.ntp.org/ntp2.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/2.openwrt.pool.ntp.org/time1.cloud.tencent.com/g' package/base-files/files/bin/config_generate
sed -i 's/3.openwrt.pool.ntp.org/time2.cloud.tencent.com/g' package/base-files/files/bin/config_generate
