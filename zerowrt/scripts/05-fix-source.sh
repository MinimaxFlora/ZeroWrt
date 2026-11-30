#!/bin/bash
#
# 05-fix-source.sh
# 源码/软件包的编译修补: clang、LTO、gcc 15/16、musl/perf 说明
#

# ---------------------------------------------------------------------------
# clang (KERNEL_CLANG_LTO=y)
# ---------------------------------------------------------------------------
# 完全按 sbwml 的 04-fix_kmod.sh 来: clang 模式下有几个内核模块编不过, 他是换自己的
# fork / 打补丁解决的, 这里照抄同样的处理。
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    # 1) xtables-addons 模块 -> 他的 fork (分支 openwrt-25.12)
    #    先 clone 到临时目录, 成功后再替换, 避免网络失败把原包弄丢
    rm -rf /tmp/fork-xtables
    if git clone --depth=1 -b openwrt-25.12 \
            https://github.com/sbwml/kmod_packages_net_xtables-addons /tmp/fork-xtables; then
        rm -rf feeds/packages/net/xtables-addons
        mv /tmp/fork-xtables feeds/packages/net/xtables-addons
    else
        echo "  note: xtables-addons fork clone failed, keep original"
    fi

    # 2) netatop: Makefile 里直接用 $(MAKE), 换成 $(KERNEL_MAKE) + 源码补丁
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

    # 5) coova-chilli 模块 -> 他的 fork
    rm -rf /tmp/fork-coova
    if git clone --depth=1 \
            https://github.com/sbwml/kmod_packages_net_coova-chilli /tmp/fork-coova; then
        rm -rf feeds/packages/net/coova-chilli
        mv /tmp/fork-coova feeds/packages/net/coova-chilli
    else
        echo "  note: coova-chilli fork clone failed, keep original"
    fi

    # 6) linux-atm: kernel.mk 必须放在 package.mk 之后 (0005 在 clang 下重定义了 MAKE)
    if [ -f package/network/utils/linux-atm/Makefile ]; then
        curl -fsS "$mirror/zerowrt/patch/clang/linux-atm/openwrt-fix-build-with-clang.patch" \
            | patch -p1 --forward >/dev/null 2>&1 \
            || echo "  note: linux-atm clang patch skipped (already applied?)"
        rm -f package/network/utils/linux-atm/Makefile.rej
    fi

    # 7) Realtek 无线驱动: clang 编不过, 按他的做法标 @BROKEN (只影响 clang 构建)
    for d in package/kernel/rtl8812au-ct package/kernel/rtl8822cs package/kernel/rtl8852au feeds/packages/net/jool; do
        [ -f "$d/Makefile" ] || continue
        sed -i 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/' "$d/Makefile"
        echo "  @BROKEN: $d"
    done
fi