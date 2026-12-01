#!/bin/bash -e
#
# 00-prepare_base.sh
# 在 OpenWrt 源码树里执行: 基础系统、驱动、Web 服务、默认配置
#

# ---------------------------------------------------------------------------
# generic-25.12 系列补丁 (来源: sbwml/r4s_build_script), 必须按编号顺序应用
#   0001/0002 UPX 工具与 rootfs 压缩   0003 UCI 文件保持可读写
#   0004 从本地源安装 kmod             0005 kernel 支持 clang 编译
#   0006 out-of-tree kernel config     0007 补 linux 6.11 缺的 config
#   0008 meson 交叉编译 platform 变量  0009 squashfs4 支持 lz4/zstd
#   0010 PREEMPT_RT (aarch64/x86_64)   0011 squashfs 支持 zstd 压缩
#   0012 始终收集 module symvers       0013 工具链支持 GCC 16
#   0014 mold 升级到 2.41.0            0015 默认构建 lz4
# ---------------------------------------------------------------------------
for gp in \
    0001-tools-add-upx-tools.patch \
    0002-rootfs-add-upx-compression-support.patch \
    0003-rootfs-add-r-w-permissions-for-UCI-configuration-fil.patch \
    0004-rootfs-Add-support-for-local-kmod-installation-sourc.patch \
    0005-kernel-Add-support-for-llvm-clang-compiler.patch \
    0006-build-kernel-add-out-of-tree-kernel-config.patch \
    0007-include-kernel-add-miss-config-for-linux-6.11.patch \
    0008-meson-add-platform-variable-to-cross-compilation-fil.patch \
    0009-tools-squashfs4-enable-lz4-zstd-compression-support.patch \
    0010-kernel-add-PREEMPT_RT-support-for-aarch64-x86_64.patch \
    0011-config-include-image-add-support-for-squashfs-zstd-c.patch \
    0012-include-kernel-Always-collect-module-symvers.patch \
    0013-toolchain-gcc-add-support-for-GCC-16.patch \
    0014-tools-mold-update-to-2.41.0.patch \
    0015-tools-build-lz4-by-default.patch
do
    if curl -fsS "$mirror/zerowrt/patch/generic-25.12/$gp" | patch -p1 --forward >/dev/null 2>&1; then
        echo "  generic-25.12/$gp"
    else
        echo "  warning: generic-25.12/$gp did not apply cleanly"
    fi
done

# ---------------------------------------------------------------------------
# CPU 优化 (来自 r4s 的 target-modify_for_aarch64_x86_64.patch)
#   默认 CPU_CFLAGS = -Os -pipe  ->  -O2 -mtune=generic -pipe (x86_64)
#   顺便给 aarch64/rockchip 换成 -march=armv8-a+crc+crypto (本项目暂不构建这些板子)
# ---------------------------------------------------------------------------
if curl -fsS "$mirror/zerowrt/patch/target-modify_for_aarch64_x86_64.patch" \
        | patch -p1 --forward >/dev/null 2>&1; then
    echo "  target-modify: CPU_CFLAGS = -O2 -mtune=generic -pipe"
else
    echo "  note: target-modify 未应用 (可能已打过)"
fi
rm -f include/target.mk.rej
rm -f include/target.mke

# ---------------------------------------------------------------------------
# wireless-regdb: 放开 5GHz/6GHz 的 NO-IR 限制，来自 r4s
#   (World 域 36-48 去掉 NO-IR, 6GHz 5925-7125 允许 AP; 覆盖上游同名补丁)
# ---------------------------------------------------------------------------
if [ -d package/firmware/wireless-regdb/patches ]; then
    curl -fsS "$mirror/zerowrt/patch/wireless-regdb/500-world-regd-5GHz.patch" \
        > package/firmware/wireless-regdb/patches/500-world-regd-5GHz.patch \
        || echo "  note: wireless-regdb patch download failed"
fi

# ---------------------------------------------------------------------------
# LuCI 界面增强 (来自 r4s 的 patch/luci/0001-0008)
#   重启确认弹窗 / 内存真实占用 / 存储索引只在有数据时显示 / 防火墙旧规则提示 /
#   刷新间隔设置 / docker 挂载点 / zram 的 ucitrack / dmesg 颜色
# 补丁以 feeds/luci 为根(-p1), 8 个都已对 openwrt-25.12 分支验证可应用。
# ---------------------------------------------------------------------------
if [ -d feeds/luci ]; then
    pushd feeds/luci >/dev/null
    for lp in \
        0001-luci-mod-system-add-modal-overlay-dialog-to-reboot.patch \
        0002-luci-mod-status-displays-actual-process-memory-usage.patch \
        0003-luci-mod-status-storage-index-applicable-only-to-val.patch \
        0004-luci-mod-status-firewall-disable-legacy-firewall-rul.patch \
        0005-luci-mod-system-add-refresh-interval-setting.patch \
        0006-luci-mod-system-mounts-add-docker-directory-mount-po.patch \
        0007-luci-mod-system-add-ucitrack-luci-mod-system-zram.js.patch \
        0008-luci-mod-status-dmesg-add-ANSI-terminal-color-and-re.patch
    do
        if curl -fsS "$mirror/zerowrt/patch/luci/$lp" -o /tmp/zw-luci.patch \
                && patch -p1 --forward < /tmp/zw-luci.patch >/dev/null 2>&1; then
            echo "  luci: $lp"
        else
            echo "  warning: luci/$lp did not apply cleanly"
        fi
    done
    rm -f /tmp/zw-luci.patch
    popd >/dev/null
fi

# ---------------------------------------------------------------------------
# Firewall4 增强（fullcone / bcm-fullcone / flow offload / 自定义 nft 命令）
# 补丁来自 sbwml 的 master 分支（25.12 版；6.12 分支那套是给 24.10 写的，
# 对 25.12 的 firewall4@b6e5157 打不上）。全部已对
#   firewall4 b6e5157 / libnftnl 1.3.1 / nftables 1.1.6 / luci openwrt-25.12
# 验证可累积应用。
# ---------------------------------------------------------------------------
if [ -d package/network/config/firewall4 ]; then
    # fw4 的源码镜像改成 github（默认的 git.openwrt.org 偶尔连不上）
    sed -i 's|$(PROJECT_GIT)/project|https://github.com/openwrt|g' \
        package/network/config/firewall4/Makefile

    mkdir -p package/network/config/firewall4/patches
    for fp in \
        001-fix-fw4-flow-offload.patch \
        999-01-firewall4-add-fullcone-support.patch \
        999-02-firewall4-add-bcm-fullconenat-support.patch
    do
        curl -fsS "$mirror/zerowrt/patch/firewall4/firewall4_patches/$fp" \
            > "package/network/config/firewall4/patches/$fp" \
            || echo "  note: firewall4/$fp 下载失败"
    done

    # 自定义 nft 命令支持（同时会给 firewall4 增加一个包内补丁）
    curl -fsS "$mirror/zerowrt/patch/firewall4/100-openwrt-firewall4-add-custom-nft-command-support.patch" \
        | patch -p1 --forward >/dev/null 2>&1 \
        || echo "  note: firewall4 100-custom-nft patch 未应用(可能已打)"
    rm -f package/network/config/firewall4/Makefile.rej

    # libnftnl：fullcone / brcm-fullcone 表达式
    mkdir -p package/libs/libnftnl/patches
    for lp in \
        0001-libnftnl-add-fullcone-expression-support.patch \
        0002-libnftnl-add-brcm-fullcone-support.patch
    do
        curl -fsS "$mirror/zerowrt/patch/firewall4/libnftnl/$lp" \
            > "package/libs/libnftnl/patches/$lp" \
            || echo "  note: libnftnl/$lp 下载失败"
    done
    # 补丁改了 src/Makefile.am, 必须重新生成 Makefile.in 才会把 fullcone.c 编进去。
    # 但 tarball 是 automake 1.17 生成的, OpenWrt host 是 1.18, 直接跑会
    #   "version mismatch ... aclocal to recreate aclocal.m4"
    # 所以加 PKG_FIXUP:=autoreconf, 让 autoreconf 用 1.18 的 aclocal+automake 一起重生成
    # (这就是 r4s 里注释成 "fix build on rhel9" 的那行)
    if ! grep -q '^PKG_FIXUP' package/libs/libnftnl/Makefile; then
        sed -i '/^PKG_BUILD_FLAGS[[:space:]]*:/aPKG_FIXUP:=autoreconf' package/libs/libnftnl/Makefile
    fi

    # nftables：fullcone / brcm-fullconenat 语句
    mkdir -p package/network/utils/nftables/patches
    for np in \
        0001-nftables-add-fullcone-expression-support.patch \
        0002-nftables-add-brcm-fullconenat-support.patch
    do
        curl -fsS "$mirror/zerowrt/patch/firewall4/nftables/$np" \
            > "package/network/utils/nftables/patches/$np" \
            || echo "  note: nftables/$np 下载失败"
    done

    # luci-app-firewall：fullcone / bcm-fullcone / shortcut-fe / ipv6-nat /
    # natflow / 自定义 nft 规则 / fullcone6 开关
    if [ -d feeds/luci ]; then
        pushd feeds/luci >/dev/null
        for lu in \
            0001-luci-app-firewall-add-nft-fullcone-and-bcm-fullcone-.patch \
            0002-luci-app-firewall-add-shortcut-fe-option.patch \
            0003-luci-app-firewall-add-ipv6-nat-option.patch \
            0004-luci-add-firewall-add-custom-nft-rule-support.patch \
            0005-luci-app-firewall-add-natflow-offload-support.patch \
            0006-luci-app-firewall-enable-hardware-offload-only-on-de.patch \
            0007-luci-app-firewall-add-fullcone6-option-for-nftables-.patch
        do
            curl -fsS "$mirror/zerowrt/patch/firewall4/luci-25.12/$lu" \
                | patch -p1 --forward >/dev/null 2>&1 \
                || echo "  warning: luci/$lu 未应用"
        done
        popd >/dev/null
    fi
fi

# ---------------------------------------------------------------------------
# Firewall4 各功能的后端包
#   nft-fullcone  : nft 的 fullcone 表达式内核模块(kmod-nft-fullcone)
#   nat6          : IPv6 NAT 辅助脚本
#   natflow       : natflow 加速(kmod-natflow)
#   shortcut-fe   : shortcut-fe / fast-classifier 加速
# 没有这些, LuCI 里就算有开关也只是摆设。
# ---------------------------------------------------------------------------
[ -d package/new/nft-fullcone ] || \
    git clone --depth=1 https://git.cooluc.com/sbwml/nft-fullcone package/new/nft-fullcone
[ -d package/new/nat6 ] || \
    git clone --depth=1 -b openwrt-25.12 https://github.com/sbwml/packages_new_nat6 package/new/nat6
[ -d package/new/natflow ] || \
    git clone --depth=1 https://github.com/sbwml/package_new_natflow package/new/natflow
# natflow 的 patches/101 把 6.11~6.18.21 归到
#   ip_set_id_find_byname() + ip_set_get_byindex()
# 这两个函数在 6.12 已经被删了, 而 6.12 的 ip_set_get_byname(net, nlattr, set) 正是它
# 6.18.22 分支的写法, 所以把版本条件改成 6.11.0
if [ -f package/new/natflow/patches/101-fix-compilation-error-in-natflow_common.c-for-Linux-.patch ]; then
    sed -i 's/KERNEL_VERSION(6, 18, 22)/KERNEL_VERSION(6, 11, 0)/' \
        package/new/natflow/patches/101-fix-compilation-error-in-natflow_common.c-for-Linux-.patch
fi
[ -d package/new/shortcut-fe ] || \
    git clone --depth=1 https://git.cooluc.com/sbwml/shortcut-fe package/new/shortcut-fe

# 优化 LTO 并行编译
sed -i 's/-flto=auto/-flto=jobserver/g' include/package.mk

# 禁用 attr 的 Mold 链接器
sed -i '/PKG_BUILD_PARALLEL/aPKG_BUILD_FLAGS:=no-mold' feeds/packages/utils/attr/Makefile

# sqlite3 的失败根因是工作流把环境变量 CCACHE=false 传进来了(sqlite 3.53 用 autosetup,
# 会把 CCACHE 当成 ccache 命令 -> 编译命令变成 "false x86_64-...-gcc"), 已在
# .github/workflows/build-release.yml 里改名为 CCACHE_ENABLED 并 unset CCACHE, 这里不用打补丁。

# 关闭 CPU 安全缓解措施
[ -f target/linux/x86/image/grub-efi.cfg ] && \
    sed -i 's/noinitrd/noinitrd mitigations=off/g' target/linux/x86/image/grub-efi.cfg

# 默认 LAN IP
sed -i "s/192\.168\.1\.1/${LAN:-10.0.0.1}/g" package/base-files/files/bin/config_generate

# 默认主机名 ZeroWrt
sed -i "s/OpenWrt/ZeroWrt/g" package/base-files/files/bin/config_generate

# 版本设置
#   镜像名前缀 IMG_PREFIX = <VERSION_DIST 小写>-<版本>-<board>-<subtarget>
#   VERSION_DIST 来自 CONFIG_VERSION_DIST, 它的默认值在 image-config.in 里;
#   只改 version.mk 没用(defconfig 会写回 OpenWrt), 必须改 Kconfig 的 default
sed -i 's/^\t\tdefault "OpenWrt"$/\t\tdefault "ZeroWrt"/' package/base-files/image-config.in
#   兜底: version.mk 里的默认值(VERSION_DIST / VERSION_MANUFACTURER)
sed -i 's/,OpenWrt)/,ZeroWrt)/g' include/version.mk
#   /etc/openwrt_release 的文案
sed -i "s/DISTRIB_DESCRIPTION='[^']*'/DISTRIB_DESCRIPTION='ZeroWrt-$(date +%Y%m%d)'/g" \
    package/base-files/files/etc/openwrt_release
sed -i "s/DISTRIB_REVISION='[^']*'/DISTRIB_REVISION=' By MinimaxFlora'/g" \
    package/base-files/files/etc/openwrt_release
#   /usr/lib/os-release 的 OPENWRT_RELEASE 文案
sed -i "s|^OPENWRT_RELEASE=\".*\"|OPENWRT_RELEASE=\"ZeroWrt 标准版 @R$(date +%Y%m%d) BY MinimaxFlora\"|" \
    package/base-files/files/usr/lib/os-release

# 默认 root 密码 (ROOT_PASSWORD 为空时保持 password)
default_password=$(openssl passwd -5 "${ROOT_PASSWORD:-password}")
sed -i "s|^root:[^:]*:|root:${default_password}:|" package/base-files/files/etc/shadow

# ---------------------------------------------------------------------------
# Web 服务: uhttpd -> nginx
# ---------------------------------------------------------------------------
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

# ---------------------------------------------------------------------------
# 内核驱动
# ---------------------------------------------------------------------------
# 替换 Realtek 有线网卡驱动 (R8168/8101/8125/8126/8127/8152)
rm -rf package/kernel/{r8168,r8101,r8125,r8126,r8127}
git clone --depth=1 https://github.com/sbwml/package_kernel_r8168 package/kernel/r8168
git clone --depth=1 https://github.com/sbwml/package_kernel_r8152 package/kernel/r8152
git clone --depth=1 https://github.com/sbwml/package_kernel_r8101 package/kernel/r8101
git clone --depth=1 https://github.com/sbwml/package_kernel_r8125 package/kernel/r8125
git clone --depth=1 https://github.com/sbwml/package_kernel_r8126 package/kernel/r8126
git clone --depth=1 https://github.com/sbwml/package_kernel_r8127 package/kernel/r8127

# Realtek 无线网卡驱动 (RTL8822CS / RTL8852AU)
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8822cs package/kernel/rtl8822cs
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8852au package/kernel/rtl8852au

# TCP Brutal 拥塞控制
git clone --depth=1 https://github.com/sbwml/package_kernel_tcp-brutal package/kernel/tcp-brutal

# ---------------------------------------------------------------------------
# 基础库 / 网络库
# ---------------------------------------------------------------------------
# libubox -O2
sed -i '/TARGET_CFLAGS/ s/$/ -O2/' package/libs/libubox/Makefile

# OpenSSL: KTLS + 固定随机数设备 + LTO
sed -i "/-openwrt/iOPENSSL_OPTIONS += enable-ktls '-DDEVRANDOM=\"\\\\\"/dev/urandom\\\\\"\"\'\n" package/libs/openssl/Makefile
sed -i "s/ no-lto//g" package/libs/openssl/Makefile
sed -i "/TARGET_CFLAGS +=/ s/\$/ -ffat-lto-objects/" package/libs/openssl/Makefile

# nghttp3 / ngtcp2: HTTP/3
rm -rf feeds/packages/libs/nghttp3
git clone --depth=1 https://github.com/sbwml/package_libs_nghttp3 package/libs/nghttp3
rm -rf feeds/packages/libs/ngtcp2
git clone --depth=1 https://github.com/sbwml/package_libs_ngtcp2 package/libs/ngtcp2

# curl: HTTP/3, 修复 Passwall time_pretransfer 检测
rm -rf feeds/packages/net/curl
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_curl feeds/packages/net/curl

# ---------------------------------------------------------------------------
# Docker
# ---------------------------------------------------------------------------
rm -rf feeds/luci/applications/luci-app-dockerman
git clone --depth=1 -b openwrt-25.12 https://github.com/sbwml/luci-app-dockerman feeds/luci/applications/luci-app-dockerman

rm -rf feeds/packages/utils/{docker,dockerd,containerd,runc}
git clone --depth=1 https://github.com/sbwml/packages_utils_docker feeds/packages/utils/docker
git clone --depth=1 https://github.com/sbwml/packages_utils_dockerd feeds/packages/utils/dockerd
git clone --depth=1 https://github.com/sbwml/packages_utils_containerd feeds/packages/utils/containerd
git clone --depth=1 https://github.com/sbwml/packages_utils_runc feeds/packages/utils/runc

# ---------------------------------------------------------------------------
# ttyd
# ---------------------------------------------------------------------------
sed -i 's|/bin/login|/bin/login -f root|g' feeds/packages/utils/ttyd/files/ttyd.config 2>/dev/null || true
sed -i 's/services/system/g' feeds/luci/applications/luci-app-ttyd/root/usr/share/luci/menu.d/luci-app-ttyd.json
sed -i '3 a\\t\t"order": 50,' feeds/luci/applications/luci-app-ttyd/root/usr/share/luci/menu.d/luci-app-ttyd.json
sed -i 's/procd_set_param stdout 1/procd_set_param stdout 0/g' feeds/packages/utils/ttyd/files/ttyd.init
sed -i 's/procd_set_param stderr 1/procd_set_param stderr 0/g' feeds/packages/utils/ttyd/files/ttyd.init

# ---------------------------------------------------------------------------
# Nginx
# ---------------------------------------------------------------------------
rm -rf feeds/packages/net/nginx
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/feeds_packages_net_nginx feeds/packages/net/nginx

sed -i 's/procd_set_param stdout 1/procd_set_param stdout 0/g;s/procd_set_param stderr 1/procd_set_param stderr 0/g' feeds/packages/net/nginx/files/nginx.init
sed -i 's/ubus_parallel_req 2/ubus_parallel_req 6/g' feeds/packages/net/nginx/files-luci-support/60_nginx-luci-support
sed -i '/ubus_parallel_req/a\        ubus_script_timeout 300;' feeds/packages/net/nginx/files-luci-support/60_nginx-luci-support

curl -fsS "$mirror/zerowrt/nginx/luci.locations" > feeds/packages/net/nginx/files-luci-support/luci.locations
curl -fsS "$mirror/zerowrt/nginx/uci.conf.template" > feeds/packages/net/nginx-util/files/uci.conf.template

sed -i '/\/etc\/nginx\/uci.conf.template/d' feeds/packages/net/nginx-util/Makefile

# uWSGI
sed -i '$a cgi-timeout = 600' feeds/packages/net/uwsgi/files-luci-support/luci-*.ini
sed -i '/limit-as/c\limit-as = 5000' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i "s/procd_set_param stderr 1/procd_set_param stderr 0/g" feeds/packages/net/uwsgi/files/uwsgi.init
sed -i 's/threads = 1/threads = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/processes = 3/processes = 4/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/cheaper = 1/cheaper = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini
sed -i 's/cheaper-initial = 1/cheaper-initial = 2/g' feeds/packages/net/uwsgi/files-luci-support/luci-webui.ini

# ---------------------------------------------------------------------------
# rpcd / LuCI
# ---------------------------------------------------------------------------
sed -i 's/option timeout 30/option timeout 60/g' package/system/rpcd/files/rpcd.config
sed -i 's#20) \* 1000#60) \* 1000#g' feeds/luci/modules/luci-base/htdocs/luci-static/resources/rpc.js

# 移除 LuCI 描述中的多余换行
sed -i '/<br \/>/d' feeds/luci/modules/luci-compat/luasrc/view/cbi/full_valuefooter.htm

# ---------------------------------------------------------------------------
# Shell / profile / 字体
# ---------------------------------------------------------------------------
sed -i 's#\\u@\\h:\\w\\\$#\\[\\e[32;1m\\][\\u@\\h\\[\\e[0m\\] \\[\\033[01;34m\\]\\W\\[\\033[00m\\]\\[\\e[32;1m\\]]\\[\\e[0m\\]\\\$#g' package/base-files/files/etc/profile
sed -ri 's/(export PATH=")[^"]*/\1%PATH%:\/opt\/bin:\/opt\/sbin:\/opt\/usr\/bin:\/opt\/usr\/sbin/' package/base-files/files/etc/profile
sed -i '/ENV/i\export TERM=xterm-color' package/base-files/files/etc/profile

# bash 作为默认 shell
sed -i 's#ash#bash#g' package/base-files/files/etc/passwd
sed -i '\#export ENV=/etc/shinit#a export HISTCONTROL=ignoredups' package/base-files/files/etc/profile
mkdir -p files/root
curl -fsS "$mirror/zerowrt/files/root/.bash_profile" -o files/root/.bash_profile
curl -fsS "$mirror/zerowrt/files/root/.bashrc" -o files/root/.bashrc

# BusyBox 的 profile.d
sed -i '/profile\.d/d' package/utils/busybox/Makefile

# 登录横幅
mkdir -p files/etc
curl -fsS "$mirror/zerowrt/files/etc/banner" -o files/etc/banner

# sysctl / 内核参数
mkdir -p files/etc/sysctl.d
for conf in 10-default.conf 15-vm-swappiness.conf 16-udp-buffer-size.conf; do
    curl -fsS "$mirror/zerowrt/files/etc/sysctl.d/$conf" -o "files/etc/sysctl.d/$conf"
done

# NTP: 国内时间服务器
sed -i 's/0.openwrt.pool.ntp.org/ntp1.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/1.openwrt.pool.ntp.org/ntp2.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/2.openwrt.pool.ntp.org/time1.cloud.tencent.com/g' package/base-files/files/bin/config_generate
sed -i 's/3.openwrt.pool.ntp.org/time2.cloud.tencent.com/g' package/base-files/files/bin/config_generate
