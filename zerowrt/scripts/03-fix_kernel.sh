#!/bin/bash
#
# 03-fix_kernel.sh
# 内核补丁: BBRv3 + LRNG (kernel 6.12)
#
# 补丁来源: QiuSimons/YAOF  PATCH/kernel/{bbr3,lrng}  @21d65ea (6.12 系列)
# 放置位置和 YAOF 保持一致:
#   bbr3 -> target/linux/generic/backport-<ver>/  原地把 net/ipv4/tcp_bbr.c 升级到 v3
#          (配置符号仍是 CONFIG_TCP_CONG_BBR, 由 kmod-tcp-bbr 选出来, .ko 名字还是 tcp_bbr)
#   lrng -> target/linux/generic/hack-<ver>/      含回退 OpenWrt backport 的补丁, 必须最后应用
#
# 注意: 这两个是"整棵内核"级别的补丁, 应用顺序必须严格按 list.txt 的文件名排序。
#       lrng 的 0026~0029 是 undo/revert 补丁, 依赖前面 0000~0025 和 OpenWrt 自带 backport,
#       所以只能放 hack/ (backport -> pending -> hack 的应用顺序在最后)。
#

PATCH_SET=kernel-6.12

# 目标内核版本, 从 target/linux/generic/kernel-6.x 里取
KV=$(ls target/linux/generic/kernel-6.* 2>/dev/null | sed 's#.*kernel-##' | head -1)
[ -n "$KV" ] || KV=6.12
echo -e "  kernel patchver: $KV"

fetch_patch_set() {
    local set="$1" dest="$2"
    local list name ok=0 bad=0
    if ! list=$(curl -fsS "$mirror/zerowrt/patch/$PATCH_SET/$set/list.txt"); then
        echo -e "  ${RED_COLOR}cannot read $PATCH_SET/$set/list.txt${RES}"
        return 1
    fi
    mkdir -p "$dest"
    for name in $list; do
        if curl -fsS "$mirror/zerowrt/patch/$PATCH_SET/$set/$name" -o "$dest/$name"; then
            ok=$((ok + 1))
        else
            echo -e "  ${RED_COLOR}download failed: $set/$name${RES}"
            bad=$((bad + 1))
        fi
    done
    echo -e "  ${GREEN_COLOR}$set:${RES} $ok patch(es) -> $dest${bad:+, $bad failed}"
    [ "$bad" -eq 0 ]
}

# ---------------------------------------------------------------------------
# BBRv3
# ---------------------------------------------------------------------------
if [ "$ENABLE_BBR3" = "y" ]; then
    echo -e "${GREEN_COLOR}BBRv3 patches ...${RES}"
    fetch_patch_set bbr3 "target/linux/generic/backport-$KV" || exit 1
fi

# ---------------------------------------------------------------------------
# LRNG
# ---------------------------------------------------------------------------
if [ "$ENABLE_LRNG" = "y" ]; then
    echo -e "${GREEN_COLOR}LRNG patches ...${RES}"
    fetch_patch_set lrng "target/linux/generic/hack-$KV" || exit 1

    # LRNG 的选项是内核原始符号(config-6.12), 不是 OpenWrt 的 .config
    conf="target/linux/generic/config-$KV"
    if [ -f "$conf" ] && ! grep -q '^CONFIG_LRNG=y' "$conf"; then
        cat >> "$conf" <<'EOF'

# LRNG (ZeroWrt, 参考 QiuSimons/YAOF)
# CONFIG_RANDOM_DEFAULT_IMPL is not set
CONFIG_LRNG=y
CONFIG_LRNG_DEV_IF=y
# CONFIG_LRNG_IRQ is not set
CONFIG_LRNG_JENT=y
CONFIG_LRNG_CPU=y
# CONFIG_LRNG_SCHED is not set
CONFIG_LRNG_SELFTEST=y
# CONFIG_LRNG_SELFTEST_PANIC is not set
EOF
        echo -e "  ${GREEN_COLOR}config-$KV:${RES} LRNG options appended"
    fi
fi
