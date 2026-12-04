#!/bin/bash

# ---------------------------------------------------------------------------
# clang (KERNEL_CLANG_LTO=y)
# ---------------------------------------------------------------------------
# 这几个内核模块在 clang 下编不过: 换 fork 或打补丁
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    # xtables-addons: 用我们的 fork (3.27 + 8 个补丁, 0008 修 mconfig 路径)
    rm -rf feeds/packages/net/xtables-addons
    git clone --depth=1 -b openwrt-25.12 \
        https://github.com/MinimaxFlora/kmod_packages_net_xtables-addons \
        feeds/packages/net/xtables-addons

    # netatop
    sed -i 's/$(MAKE)/$(KERNEL_MAKE)/g' feeds/packages/admin/netatop/Makefile
    curl -fsS "$mirror/zerowrt/patch/clang/netatop/900-fix-build-with-clang.patch" \
        > feeds/packages/admin/netatop/patches/900-fix-build-with-clang.patch

    # dmx_usb_module
    rm -rf feeds/packages/libs/dmx_usb_module
    git clone --depth=1 https://git.cooluc.com/sbwml/feeds_packages_libs_dmx_usb_module \
        feeds/packages/libs/dmx_usb_module

    # macremapper
    curl -fsS "$mirror/zerowrt/patch/clang/macremapper/100-macremapper-fix-clang-build.patch" \
        | patch -p1

    # coova-chilli module
    rm -rf feeds/packages/net/coova-chilli
    git clone --depth=1 https://github.com/sbwml/kmod_packages_net_coova-chilli \
        feeds/packages/net/coova-chilli

    # linux-atm: clang 下 MAKE 被重定义, include 顺序要换
    curl -fsS "$mirror/zerowrt/patch/clang/linux-atm/openwrt-fix-build-with-clang.patch" \
        | patch -p1

    # Realtek 无线驱动在 clang 下编不过, 标 @BROKEN 让构建跳过
    for d in package/kernel/rtl8812au-ct package/kernel/rtl8822cs package/kernel/rtl8852au; do
        [ -f "$d/Makefile" ] && sed -i 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/' "$d/Makefile"
    done
fi

# jool: common / nat64 / siit 是三次独立的 make M=, modpost 看不到 common 导出的符号,
# 会报 jool_nat64_get 等 undefined。补丁把 common 的 Module.symvers 传给 modpost;
# 打不上就直接停, 否则 jool 会悄悄从镜像里消失。
if ! curl -fsS "$mirror/zerowrt/patch/jool/0001-jool-Makefile-modpost-see-common-symvers.patch" \
        | (cd feeds/packages && patch -p1); then
    echo "  error: jool Makefile patch failed to apply"
    exit 1
fi

# libsodium - fix build with lto (GNU BUG - 89147)
sed -i "/CONFIGURE_ARGS/i\TARGET_CFLAGS += -ffat-lto-objects\n" feeds/packages/libs/libsodium/Makefile

# haproxy - fix build with quictls
sed -i '/USE_QUIC_OPENSSL_COMPAT/d' feeds/packages/net/haproxy/Makefile

# ksmbd luci - 权限收紧
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/luci/applications/luci-app-ksmbd/htdocs/luci-static/resources/view/ksmbd.js

# ksmbd tools
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/ksmbd-tools/files/ksmbd.config.example
sed -i 's/bind interfaces only = yes/bind interfaces only = no/g' feeds/packages/net/ksmbd-tools/files/ksmbd.conf.template

# fix gcc-15.0.1 gnu17
if [ "$USE_GCC15" = "y" ] || [ "$USE_GCC16" = "y" ]; then
    # xl2tpd
    sed -i '/ifneq (0,0)/i TARGET_CFLAGS += -std=gnu17\n' feeds/packages/net/xl2tpd/Makefile
fi

# fix gcc-16.1.0
if [ "$USE_GCC16" = "y" ]; then
    # elfutils lto
    curl -fsS "$mirror/zerowrt/patch/packages-patches_gcc16/elfutils/900-fix-gcc16-null-dereference-with-lto.patch" \
        > package/libs/elfutils/patches/900-fix-gcc16-null-dereference-with-lto.patch \
        || echo "  note: elfutils gcc16 patch download failed"
    # libwebsockets
    mkdir -p feeds/packages/libs/libwebsockets/patches
    curl -fsS "$mirror/zerowrt/patch/packages-patches_gcc16/libwebsockets/900-fix-build-for-gcc-16.patch" \
        > feeds/packages/libs/libwebsockets/patches/900-fix-build-for-gcc-16.patch \
        || echo "  note: libwebsockets gcc16 patch download failed"
    # bash
    sed -i "/PKG_INSTALL:=/i\PKG_BUILD_FLAGS:=no-lto" feeds/packages/utils/bash/Makefile
fi
