#!/bin/bash -e
#
# 00-prepare_base.sh
# Run inside the OpenWrt source tree: base system, drivers, web server, default config
#

# ---------------------------------------------------------------------------
# generic-25.12 patch series (source: sbwml/r4s_build_script), must be applied in numeric order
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
# CPU tuning: CPU_CFLAGS changes from -Os -pipe to -O2 -mtune=generic -pipe
# ---------------------------------------------------------------------------
if curl -fsS "$mirror/zerowrt/patch/target-modify_for_aarch64_x86_64.patch" \
        | patch -p1 --forward >/dev/null 2>&1; then
    echo "  target-modify: CPU_CFLAGS = -O2 -mtune=generic -pipe"
else
    echo "  note: target-modify not applied (may already be patched)"
fi
rm -f include/target.mk.rej
rm -f include/target.mke

# wireless-regdb: relax the 5GHz/6GHz NO-IR restriction (overrides the upstream patch of the same name)
if [ -d package/firmware/wireless-regdb/patches ]; then
    curl -fsS "$mirror/zerowrt/patch/wireless-regdb/500-world-regd-5GHz.patch" \
        > package/firmware/wireless-regdb/patches/500-world-regd-5GHz.patch \
        || echo "  note: wireless-regdb patch download failed"
fi

# LuCI UI enhancements (r4s patch/luci/0001-0008), rooted at feeds/luci (-p1)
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
# Firewall4 enhancements (fullcone / bcm-fullcone / flow offload / custom nft commands)
# Patches come from the sbwml 25.12 set, verified against firewall4 b6e5157 / libnftnl 1.3.1 / nftables 1.1.6
# ---------------------------------------------------------------------------
if [ -d package/network/config/firewall4 ]; then
    # Point the fw4 source mirror at github (the default git.openwrt.org is sometimes unreachable)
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
            || echo "  note: firewall4/$fp download failed"
    done

    # Custom nft command support (also adds an in-package patch to firewall4)
    curl -fsS "$mirror/zerowrt/patch/firewall4/100-openwrt-firewall4-add-custom-nft-command-support.patch" \
        | patch -p1 --forward >/dev/null 2>&1 \
        || echo "  note: firewall4 100-custom-nft patch not applied (may already be patched)"
    rm -f package/network/config/firewall4/Makefile.rej

    # libnftnl: fullcone / brcm-fullcone expressions
    mkdir -p package/libs/libnftnl/patches
    for lp in \
        0001-libnftnl-add-fullcone-expression-support.patch \
        0002-libnftnl-add-brcm-fullcone-support.patch
    do
        curl -fsS "$mirror/zerowrt/patch/firewall4/libnftnl/$lp" \
            > "package/libs/libnftnl/patches/$lp" \
            || echo "  note: libnftnl/$lp download failed"
    done
    # The patch edits src/Makefile.am, so Makefile.in must be regenerated to compile fullcone.c in;
    # the automake version in the tarball differs from the OpenWrt host one, regenerate with PKG_FIXUP:=autoreconf
    if ! grep -q '^PKG_FIXUP' package/libs/libnftnl/Makefile; then
        sed -i '/^PKG_BUILD_FLAGS[[:space:]]*:/aPKG_FIXUP:=autoreconf' package/libs/libnftnl/Makefile
    fi

    # nftables: fullcone / brcm-fullconenat statements
    mkdir -p package/network/utils/nftables/patches
    for np in \
        0001-nftables-add-fullcone-expression-support.patch \
        0002-nftables-add-brcm-fullconenat-support.patch
    do
        curl -fsS "$mirror/zerowrt/patch/firewall4/nftables/$np" \
            > "package/network/utils/nftables/patches/$np" \
            || echo "  note: nftables/$np download failed"
    done

    # luci-app-firewall: fullcone / bcm-fullcone / shortcut-fe / ipv6-nat /
    # natflow / custom nft rules / fullcone6 switch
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
                || echo "  warning: luci/$lu not applied"
        done
        popd >/dev/null
    fi
fi

# ---------------------------------------------------------------------------
# Backend packages for the Firewall4 features (nft-fullcone / nat6 / natflow / shortcut-fe)
# Without these kmods the matching LuCI switches do nothing
# ---------------------------------------------------------------------------
[ -d package/new/nft-fullcone ] || \
    git clone --depth=1 https://github.com/MinimaxFlora/nft-fullcone package/new/nft-fullcone
[ -d package/new/nat6 ] || \
    git clone --depth=1 -b openwrt-25.12 https://github.com/sbwml/packages_new_nat6 package/new/nat6
[ -d package/new/natflow ] || \
    git clone --depth=1 https://github.com/MinimaxFlora/package_new_natflow package/new/natflow
[ -d package/new/shortcut-fe ] || \
    git clone --depth=1 https://github.com/MinimaxFlora/shortcut-fe package/new/shortcut-fe

# Improve LTO parallel builds
sed -i 's/-flto=auto/-flto=jobserver/g' include/package.mk

# Disable the mold linker for attr
sed -i '/PKG_BUILD_PARALLEL/aPKG_BUILD_FLAGS:=no-mold' feeds/packages/utils/attr/Makefile

# Disable CPU security mitigations
[ -f target/linux/x86/image/grub-efi.cfg ] && \
    sed -i 's/noinitrd/noinitrd mitigations=off/g' target/linux/x86/image/grub-efi.cfg

# Default LAN IP
sed -i "s/192\.168\.1\.1/${LAN:-10.0.0.1}/g" package/base-files/files/bin/config_generate

# Default hostname ZeroWrt
sed -i "s/OpenWrt/ZeroWrt/g" package/base-files/files/bin/config_generate

# Version setup: the VERSION_DIST default lives in the Kconfig of image-config.in,
# editing version.mk alone is useless (defconfig writes OpenWrt back)
sed -i 's/^\t\tdefault "OpenWrt"$/\t\tdefault "ZeroWrt"/' package/base-files/image-config.in
#   Fallback: defaults in version.mk (VERSION_DIST / VERSION_MANUFACTURER)
sed -i 's/,OpenWrt)/,ZeroWrt)/g' include/version.mk
#   Text of /etc/openwrt_release
sed -i "s/DISTRIB_DESCRIPTION='[^']*'/DISTRIB_DESCRIPTION='ZeroWrt-$(date +%Y%m%d)'/g" \
    package/base-files/files/etc/openwrt_release
sed -i "s/DISTRIB_REVISION='[^']*'/DISTRIB_REVISION=' By MinimaxFlora'/g" \
    package/base-files/files/etc/openwrt_release
#   OPENWRT_RELEASE text in /usr/lib/os-release
sed -i "s|^OPENWRT_RELEASE=\".*\"|OPENWRT_RELEASE=\"ZeroWrt 标准版 @R$(date +%Y%m%d) BY MinimaxFlora\"|" \
    package/base-files/files/usr/lib/os-release

# Default root password (stays password when ROOT_PASSWORD is empty)
default_password=$(openssl passwd -5 "${ROOT_PASSWORD:-password}")
sed -i "s|^root:[^:]*:|root:${default_password}:|" package/base-files/files/etc/shadow

# ---------------------------------------------------------------------------
# Web server: uhttpd -> nginx
# ---------------------------------------------------------------------------
sed -i 's/+uhttpd /+luci-nginx /g' feeds/luci/collections/luci/Makefile
sed -i 's/+uhttpd-mod-ubus //' feeds/luci/collections/luci/Makefile
sed -i 's/+uhttpd /+luci-nginx /g' feeds/luci/collections/luci-light/Makefile
sed -i "s/+luci /+luci-nginx /g" feeds/luci/collections/luci-ssl-openssl/Makefile
sed -i "s/+luci /+luci-nginx /g" feeds/luci/collections/luci-ssl/Makefile
sed -i 's/+uhttpd +uhttpd-mod-ubus /+luci-nginx /g' feeds/packages/net/wg-installer/Makefile

# Drop the uhttpd-mod-ubus dependency from LuCI Light
sed -i '/uhttpd-mod-ubus/d' feeds/luci/collections/luci-light/Makefile

# Fix the LuCI Nginx dependency config
sed -i 's/+luci-nginx \\$/+luci-nginx/' feeds/luci/collections/luci-light/Makefile

# ---------------------------------------------------------------------------
# Kernel drivers
# ---------------------------------------------------------------------------
# Replace the Realtek wired NIC drivers (R8168/8101/8125/8126/8127/8152)
rm -rf package/kernel/{r8168,r8101,r8125,r8126,r8127}
git clone --depth=1 https://github.com/sbwml/package_kernel_r8168 package/kernel/r8168
git clone --depth=1 https://github.com/sbwml/package_kernel_r8152 package/kernel/r8152
git clone --depth=1 https://github.com/sbwml/package_kernel_r8101 package/kernel/r8101
git clone --depth=1 https://github.com/sbwml/package_kernel_r8125 package/kernel/r8125
git clone --depth=1 https://github.com/sbwml/package_kernel_r8126 package/kernel/r8126
git clone --depth=1 https://github.com/sbwml/package_kernel_r8127 package/kernel/r8127

# Realtek wireless NIC drivers (RTL8822CS / RTL8852AU)
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8822cs package/kernel/rtl8822cs
git clone --depth=1 https://github.com/sbwml/package_kernel_rtl8852au package/kernel/rtl8852au

# TCP Brutal congestion control
git clone --depth=1 https://github.com/sbwml/package_kernel_tcp-brutal package/kernel/tcp-brutal

# ---------------------------------------------------------------------------
# Base libraries / network libraries
# ---------------------------------------------------------------------------
# libubox -O2
sed -i '/TARGET_CFLAGS/ s/$/ -O2/' package/libs/libubox/Makefile

# OpenSSL: KTLS + fixed random device + LTO
sed -i "/-openwrt/iOPENSSL_OPTIONS += enable-ktls '-DDEVRANDOM=\"\\\\\"/dev/urandom\\\\\"\"\'\n" package/libs/openssl/Makefile
sed -i "s/ no-lto//g" package/libs/openssl/Makefile
sed -i "/TARGET_CFLAGS +=/ s/\$/ -ffat-lto-objects/" package/libs/openssl/Makefile

# nghttp3 / ngtcp2: HTTP/3
rm -rf feeds/packages/libs/nghttp3
git clone --depth=1 https://github.com/sbwml/package_libs_nghttp3 package/libs/nghttp3
rm -rf feeds/packages/libs/ngtcp2
git clone --depth=1 https://github.com/sbwml/package_libs_ngtcp2 package/libs/ngtcp2

# curl: HTTP/3, fixes the Passwall time_pretransfer check
rm -rf feeds/packages/net/curl
git clone --depth=1 https://github.com/sbwml/feeds_packages_net_curl feeds/packages/net/curl

# ---------------------------------------------------------------------------
# Docker
# ---------------------------------------------------------------------------
rm -rf feeds/luci/applications/luci-app-dockerman
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/luci-app-dockerman feeds/luci/applications/luci-app-dockerman

rm -rf feeds/packages/utils/{docker,dockerd,containerd,runc}
git clone --depth=1 https://github.com/MinimaxFlora/packages_utils_docker feeds/packages/utils/docker
git clone --depth=1 https://github.com/MinimaxFlora/packages_utils_dockerd feeds/packages/utils/dockerd
git clone --depth=1 https://github.com/MinimaxFlora/packages_utils_containerd feeds/packages/utils/containerd
git clone --depth=1 https://github.com/MinimaxFlora/packages_utils_runc feeds/packages/utils/runc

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

# Remove extra line breaks from LuCI descriptions
sed -i '/<br \/>/d' feeds/luci/modules/luci-compat/luasrc/view/cbi/full_valuefooter.htm

# ---------------------------------------------------------------------------
# Shell / profile / font
# ---------------------------------------------------------------------------
sed -i 's#\\u@\\h:\\w\\\$#\\[\\e[32;1m\\][\\u@\\h\\[\\e[0m\\] \\[\\033[01;34m\\]\\W\\[\\033[00m\\]\\[\\e[32;1m\\]]\\[\\e[0m\\]\\\$#g' package/base-files/files/etc/profile
sed -ri 's/(export PATH=")[^"]*/\1%PATH%:\/opt\/bin:\/opt\/sbin:\/opt\/usr\/bin:\/opt\/usr\/sbin/' package/base-files/files/etc/profile
sed -i '/ENV/i\export TERM=xterm-color' package/base-files/files/etc/profile

# bash as the default shell
sed -i 's#ash#bash#g' package/base-files/files/etc/passwd
sed -i '\#export ENV=/etc/shinit#a export HISTCONTROL=ignoredups' package/base-files/files/etc/profile
mkdir -p files/root
curl -fsS "$mirror/zerowrt/files/root/.bash_profile" -o files/root/.bash_profile
curl -fsS "$mirror/zerowrt/files/root/.bashrc" -o files/root/.bashrc

# BusyBox profile.d
sed -i '/profile\.d/d' package/utils/busybox/Makefile

# Login banner
mkdir -p files/etc
curl -fsS "$mirror/zerowrt/files/etc/banner" -o files/etc/banner

# sysctl / kernel parameters
mkdir -p files/etc/sysctl.d
for conf in 10-default.conf 15-vm-swappiness.conf 16-udp-buffer-size.conf; do
    curl -fsS "$mirror/zerowrt/files/etc/sysctl.d/$conf" -o "files/etc/sysctl.d/$conf"
done

# NTP: mainland China time servers
sed -i 's/0.openwrt.pool.ntp.org/ntp1.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/1.openwrt.pool.ntp.org/ntp2.aliyun.com/g' package/base-files/files/bin/config_generate
sed -i 's/2.openwrt.pool.ntp.org/time1.cloud.tencent.com/g' package/base-files/files/bin/config_generate
sed -i 's/3.openwrt.pool.ntp.org/time2.cloud.tencent.com/g' package/base-files/files/bin/config_generate
