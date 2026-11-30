#!/bin/bash

# ---------------------------------------------------------------------------
# clang (KERNEL_CLANG_LTO=y)
# 完全按 sbwml 的 04-fix_kmod.sh: 这几个内核模块在 clang 下编不过, 他是换 fork / 打补丁
# ---------------------------------------------------------------------------
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    # 1) xtables-addons -> 他的 fork (分支 openwrt-25.12)
    rm -rf /tmp/fork-xtables
    if git clone --depth=1 -b openwrt-25.12 \
            https://github.com/sbwml/kmod_packages_net_xtables-addons /tmp/fork-xtables; then
        rm -rf feeds/packages/net/xtables-addons
        mv /tmp/fork-xtables feeds/packages/net/xtables-addons
        # 他的 Makefile 直接 kbuild modules。extensions/Kbuild 第一行是
        #     include ${XA_ABSTOPSRCDIR}/mconfig
        # XA_ABSTOPSRCDIR 是 autoconf 变量(abs_top_srcdir), 由顶层 Makefile 提供;
        # 跳过 configure 时它是空的 -> 变成 include /mconfig -> make 试图重造该文件 ->
        # "No rule to make target '../mconfig'"。kbuild 命令行把它传进去即可。
        python3 - <<'PY' || echo "  note: xtables-addons XA_ABSTOPSRCDIR hook failed"
p = "feeds/packages/net/xtables-addons/Makefile"
s = open(p).read()
if "XA_ABSTOPSRCDIR" in s:
    print("  xtables-addons: already patched")
else:
    old = '\t\tM="$(PKG_BUILD_DIR)/extensions" \\\n'
    new = old + '\t\tXA_ABSTOPSRCDIR="$(PKG_BUILD_DIR)" \\\n'
    if old not in s:
        raise SystemExit("  note: anchor not found")
    open(p, "w").write(s.replace(old, new, 1))
    print("  xtables-addons: XA_ABSTOPSRCDIR added")
PY
    else
        echo "  note: xtables-addons fork clone failed, keep original"
    fi

    # 2) netatop: $(MAKE) -> $(KERNEL_MAKE) + 源码补丁
    if [ -f feeds/packages/admin/netatop/Makefile ]; then
        sed -i 's/$(MAKE)/$(KERNEL_MAKE)/g' feeds/packages/admin/netatop/Makefile
        mkdir -p feeds/packages/admin/netatop/patches
        curl -fsS "$mirror/zerowrt/patch/clang/netatop/900-fix-build-with-clang.patch" \
            > feeds/packages/admin/netatop/patches/900-fix-build-with-clang.patch \
            || echo "  note: netatop clang patch download failed"
    fi

    # 3) dmx_usb_module -> 他的 fork (在他自己的 gitea 上)
    rm -rf /tmp/fork-dmx
    if git clone --depth=1 \
            https://git.cooluc.com/sbwml/feeds_packages_libs_dmx_usb_module /tmp/fork-dmx; then
        rm -rf feeds/packages/libs/dmx_usb_module
        mv /tmp/fork-dmx feeds/packages/libs/dmx_usb_module
    else
        echo "  note: dmx_usb_module fork clone failed, keep original"
    fi

    # 4) macremapper: 模块 Makefile 不会自动带 clang 的 CC/LD
    if [ -f feeds/packages/kernel/macremapper/Makefile ]; then
        curl -fsS "$mirror/zerowrt/patch/clang/macremapper/100-macremapper-fix-clang-build.patch" \
            | patch -p1 --forward >/dev/null 2>&1 \
            || echo "  note: macremapper clang patch skipped (already applied?)"
        rm -f feeds/packages/kernel/macremapper/Makefile.rej
    fi

    # 5) coova-chilli -> 他的 fork
    rm -rf /tmp/fork-coova
    if git clone --depth=1 \
            https://github.com/sbwml/kmod_packages_net_coova-chilli /tmp/fork-coova; then
        rm -rf feeds/packages/net/coova-chilli
        mv /tmp/fork-coova feeds/packages/net/coova-chilli
    else
        echo "  note: coova-chilli fork clone failed, keep original"
    fi

    # 6) linux-atm: kernel.mk 必须在 package.mk 之后 (0005 在 clang 下重定义了 MAKE)
    if [ -f package/network/utils/linux-atm/Makefile ]; then
        curl -fsS "$mirror/zerowrt/patch/clang/linux-atm/openwrt-fix-build-with-clang.patch" \
            | patch -p1 --forward >/dev/null 2>&1 \
            || echo "  note: linux-atm clang patch skipped (already applied?)"
        rm -f package/network/utils/linux-atm/Makefile.rej
    fi

    # 7) clang 编不过的模块/驱动标 @BROKEN (他 04 对 rtl8812au-ct 就是这么做的)
    for d in package/kernel/rtl8812au-ct package/kernel/rtl8822cs package/kernel/rtl8852au; do
        [ -f "$d/Makefile" ] || continue
        sed -i 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/' "$d/Makefile"
        echo "  @BROKEN: $d"
    done
fi

# ---------------------------------------------------------------------------
# 下面这些和 sbwml 的 05-fix-source.sh 一致
# ---------------------------------------------------------------------------

# libsodium - fix build with lto (GNU BUG - 89147)
sed -i "/CONFIGURE_ARGS/i\TARGET_CFLAGS += -ffat-lto-objects\n" feeds/packages/libs/libsodium/Makefile

# haproxy - fix build with quictls
sed -i '/USE_QUIC_OPENSSL_COMPAT/d' feeds/packages/net/haproxy/Makefile

# ksmbd luci - 权限收紧
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/luci/applications/luci-app-ksmbd/htdocs/luci-static/resources/view/ksmbd.js

# ksmbd tools
sed -i 's/0666/0644/g;s/0777/0755/g' feeds/packages/net/ksmbd-tools/files/ksmbd.config.example
sed -i 's/bind interfaces only = yes/bind interfaces only = no/g' feeds/packages/net/ksmbd-tools/files/ksmbd.conf.template

#######################################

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
