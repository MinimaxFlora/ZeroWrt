#!/bin/bash
#
# 05-fix-source.sh
# 源码/软件包的编译修补: clang、LTO、gcc 15/16、musl/perf 说明
#

# ---------------------------------------------------------------------------
# clang (KERNEL_CLANG_LTO=y)
# ---------------------------------------------------------------------------
# generic-25.12/0005 让 KERNEL_CC 含 clang 时把 MAKE 换成 $(KERNEL_MAKE),
# 而 linux-atm 的 Makefile 里 kernel.mk 在 package.mk 之前 include, 顺序反了会编不过,
# 所以要把 kernel.mk 挪到 package.mk 之后。
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    # 1) linux-atm: kernel.mk 要放到 package.mk 之后 (0005 在 clang 模式下重定义了 MAKE)
    if [ -f package/network/utils/linux-atm/Makefile ]; then
        curl -fsS "$mirror/zerowrt/patch/clang/linux-atm/openwrt-fix-build-with-clang.patch" \
            | patch -p1 --forward >/dev/null 2>&1 \
            || echo "  note: linux-atm clang patch skipped (already applied?)"
        rm -f package/network/utils/linux-atm/Makefile.rej
    fi

    # 2) macremapper: 模块 Makefile 不会自动带上 clang 的 CC/LD
    #    (我们的配置开了 ALL_KMODS, 这个 kmod 会被编, 实测 CONFIG_PACKAGE_kmod-macremapper=m)
    if [ -f feeds/packages/kernel/macremapper/Makefile ]; then
        curl -fsS "$mirror/zerowrt/patch/clang/macremapper/100-macremapper-fix-clang-build.patch" \
            | patch -p1 --forward >/dev/null 2>&1 \
            || echo "  note: macremapper clang patch skipped (already applied?)"
        rm -f feeds/packages/kernel/macremapper/Makefile.rej
    fi

    # 3) netatop: Makefile 里直接用 $(MAKE), clang 模式下要换成 $(KERNEL_MAKE);
    #    另外它的内核模块 -Wstrict-prototypes 在 clang 下报错, 补丁加到包的 patches/
    if [ -d feeds/packages/admin/netatop ]; then
        sed -i 's/$(MAKE)/$(KERNEL_MAKE)/g' feeds/packages/admin/netatop/Makefile
        mkdir -p feeds/packages/admin/netatop/patches
        curl -fsS "$mirror/zerowrt/patch/clang/netatop/900-fix-build-with-clang.patch" \
            > feeds/packages/admin/netatop/patches/900-fix-build-with-clang.patch \
            || echo "  note: netatop clang patch download failed"
    fi
fi

# ---------------------------------------------------------------------------
# LTO 相关
# ---------------------------------------------------------------------------
# libsodium: 修 LTO 下的构建问题 (GNU BUG 89147)
if [ -f feeds/packages/libs/libsodium/Makefile ]; then
    sed -i "/CONFIGURE_ARGS/i\TARGET_CFLAGS += -ffat-lto-objects\n" feeds/packages/libs/libsodium/Makefile
fi

# haproxy: 与 quictls 组合时的编译问题
if [ -f feeds/packages/net/haproxy/Makefile ]; then
    sed -i '/USE_QUIC_OPENSSL_COMPAT/d' feeds/packages/net/haproxy/Makefile
fi

# ---------------------------------------------------------------------------
# musl / perf
# ---------------------------------------------------------------------------
# 说明: 老版本 musl (<= 1.2.4) 的 include/elf.h 只有 DT_RELR 宏, 缺 Elf32_Relr /
# Elf64_Relr 两个 typedef, 编 package/devel/perf 这类会用到它们的代码时会报未定义。
# 上游 2023-11 已补 (commit 6be7689)。25.12 用的是 musl 1.2.5, 这两个 typedef
# 已经在 include/elf.h 第 562/563 行, 所以这里不再打
# 990-add-typedefs-for-Elf64_Relr-and-Elf32_Relr.patch —— 打了也只是以 offset 再插
# 一遍, 变成重复 typedef (C11 允许重定义, 所以不报错, 但没有意义)。
# 只有将来切回 24.10 (musl 1.2.4) 或改用老 musl 时, 才需要把补丁放回
# toolchain/musl/patches/ 。

# ---------------------------------------------------------------------------
# gcc 15 / 16 的默认 C 标准变化带来的修补
# ---------------------------------------------------------------------------
if [ "$USE_GCC15" = "y" ] || [ "$USE_GCC16" = "y" ]; then
    # xl2tpd: gcc 15 起默认 gnu17, 该包需要显式指定
    if [ -f feeds/packages/net/xl2tpd/Makefile ]; then
        sed -i '/ifneq (0,0)/i TARGET_CFLAGS += -std=gnu17\n' feeds/packages/net/xl2tpd/Makefile
    fi
fi

# gcc 16 专属修补
if [ "$USE_GCC16" = "y" ]; then
    # elfutils: LTO 下的空指针解引用
    mkdir -p package/libs/elfutils/patches
    curl -fsS "$mirror/zerowrt/patch/packages-patches_gcc16/elfutils/900-fix-gcc16-null-dereference-with-lto.patch" \
        -o package/libs/elfutils/patches/900-fix-gcc16-null-dereference-with-lto.patch \
        || echo "warning: elfutils gcc16 patch not found, skip"

    # libwebsockets: gcc 16 构建失败
    if [ -d feeds/packages/libs/libwebsockets ]; then
        mkdir -p feeds/packages/libs/libwebsockets/patches
        curl -fsS "$mirror/zerowrt/patch/packages-patches_gcc16/libwebsockets/900-fix-build-for-gcc-16.patch" \
            -o feeds/packages/libs/libwebsockets/patches/900-fix-build-for-gcc-16.patch \
            || echo "warning: libwebsockets gcc16 patch not found, skip"
    fi

    # bash: gcc 16 + LTO 组合下构建失败
    if [ -f feeds/packages/utils/bash/Makefile ]; then
        sed -i "/PKG_INSTALL:=/i\PKG_BUILD_FLAGS:=no-lto" feeds/packages/utils/bash/Makefile
    fi
fi
