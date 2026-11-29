#!/bin/bash -e
#
# 01-prepare_base-mainline.sh
# 主线相关: AutoCore、kernel vermagic、BBRv3 / LRNG / BTF 内核补丁
#
# 内核补丁的写法对齐 sbwml/r4s_build_script:
#   BBRv3 -> target/linux/generic/backport-6.12/   (原地升级 net/ipv4/tcp_bbr.c)
#   LRNG  -> target/linux/generic/hack-6.12/       (含 undo/revert, 必须最后应用)
#   BTF   -> target/linux/generic/hack-6.12/990-btf-...
# 补丁本体在 zerowrt/patch/kernel-6.12/ 下, 文件名前缀决定应用顺序
#

# AutoCore: 系统信息与硬件监控组件
rm -rf package/system/autocore
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/autocore package/system/autocore

# kernel vermagic
# 让内核 vermagic 只跟 kernel 版本(hash)相关, 保证同一内核版本下编译的 kmod 可以复用
sed -ie 's/^\(.\).*vermagic$/\1cp $(TOPDIR)\/.vermagic $(LINUX_DIR)\/.vermagic/' include/kernel-defaults.mk
grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}' > .vermagic

# BBRv3 - linux-6.12 (默认无条件应用, 和 r4s 一样; 由 25-config-common 里的
# CONFIG_PACKAGE_kmod-tcp-bbr=y 把它编成模块)
pushd target/linux/generic/backport-6.12
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0001-net-tcp_bbr-broaden-app-limited-rate-sample-detectio.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0002-net-tcp_bbr-v2-shrink-delivered_mstamp-first_tx_msta.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0003-net-tcp_bbr-v2-snapshot-packets-in-flight-at-transmi.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0004-net-tcp_bbr-v2-count-packets-lost-over-TCP-rate-samp.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0005-net-tcp_bbr-v2-export-FLAG_ECE-in-rate_sample.is_ece.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0006-net-tcp_bbr-v2-introduce-ca_ops-skb_marked_lost-CC-m.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0007-net-tcp_bbr-v2-adjust-skb-tx.in_flight-upon-merge-in.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0008-net-tcp_bbr-v2-adjust-skb-tx.in_flight-upon-split-in.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0009-net-tcp-add-new-ca-opts-flag-TCP_CONG_WANTS_CE_EVENT.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0010-net-tcp-re-generalize-TSO-sizing-in-TCP-CC-module-AP.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0011-net-tcp-add-fast_ack_mode-1-skip-rwin-check-in-tcp_f.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0012-net-tcp_bbr-v2-record-app-limited-status-of-TLP-repa.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0013-net-tcp_bbr-v2-inform-CC-module-of-losses-repaired-b.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0014-net-tcp_bbr-v2-introduce-is_acking_tlp_retrans_seq-i.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0015-tcp-introduce-per-route-feature-RTAX_FEATURE_ECN_LOW.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0016-net-tcp_bbr-v3-update-TCP-bbr-congestion-control-mod.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0017-net-tcp_bbr-v3-ensure-ECN-enabled-BBR-flows-set-ECT-.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0018-tcp-export-TCPI_OPT_ECN_LOW-in-tcp_info-tcpi_options.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0019-x86-cfi-bpf-Add-tso_segs-and-skb_marked_lost-to-bpf_.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/bbr3/010-bbr3-0020-net-tcp_bbr-add-lfn-loss-tolerance.patch"
    popd
    n=$(ls target/linux/generic/backport-6.12/010-bbr3-*.patch 2>/dev/null | wc -l)
    [ "$n" -eq 20 ] || { echo "BBRv3 补丁数量不对: $n / 20"; exit 1; }
    echo "  BBRv3: $n patch(es)"

# LRNG - linux-6.12 (同样默认无条件应用)
pushd target/linux/generic/hack-6.12
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0000-000001-backport-scheduler-add.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0001-LRNG-Entropy-Source-and-DRNG-Manager.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0002-LRNG-allocate-one-DRNG-instance-per-NUMA-node.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0003-LRNG-proc-interface.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0004-LRNG-add-switchable-DRNG-support.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0005-LRNG-add-common-generic-hash-support.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0006-crypto-DRBG-externalize-DRBG-functions-for-LRNG.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0007-LRNG-add-SP800-90A-DRBG-extension.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0008-LRNG-add-kernel-crypto-API-PRNG-extension.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0009-LRNG-add-atomic-DRNG-implementation.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0010-LRNG-add-common-timer-based-entropy-source-code.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0011-LRNG-add-interrupt-entropy-source.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0012-scheduler-add-entropy-sampling-hook.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0013-LRNG-add-scheduler-based-entropy-source.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0014-LRNG-add-SP800-90B-compliant-health-tests.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0015-LRNG-add-random.c-entropy-source-support.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0016-LRNG-CPU-entropy-source.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0017-LRNG-add-Jitter-RNG-fast-noise-source.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0018-LRNG-add-option-to-enable-runtime-entropy-rate-c.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0019-LRNG-add-interface-for-gathering-of-raw-entropy.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0020-LRNG-add-power-on-and-runtime-self-tests.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0021-LRNG-sysctls-and-proc-interface.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0022-LRMG-add-drop-in-replacement-random-4-API.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0023-LRNG-add-kernel-crypto-API-interface.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0024-LRNG-add-dev-lrng-device-file-support.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0025-LRNG-add-hwrand-framework-interface.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0026-01-undo-backport-scheduler-add.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0027-02-revert_chacha20_api_update.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0028-03-revert_vdso_api_update.patch"
    curl -Os "$mirror/zerowrt/patch/kernel-6.12/lrng/011-LRNG-0029-04-revert_sysctl_api_update.patch"
    popd
    n=$(ls target/linux/generic/hack-6.12/011-LRNG-*.patch 2>/dev/null | wc -l)
    [ "$n" -eq 30 ] || { echo "LRNG 补丁数量不对: $n / 30"; exit 1; }
    echo "  LRNG: $n patch(es)"

# LRNG 的内核选项直接写进 target/linux/generic/config-6.12 (内核原始符号)。
# 不用 generic-25.12/0006 的 CONFIG_KERNEL_LRNG hook: 那会把 CONFIG_LRNG 在
# .config.target 和 .config.set 里各写一遍, kconfig 认为配置被改过就会 "Restart config"
# 并交互提问, CI 没 stdin -> syncconfig Error 1 (2026-11-30 的构建就是这么挂的)。
conf=target/linux/generic/config-6.12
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
    echo "  LRNG: config-6.12 options appended"
fi

# ---------------------------------------------------------------------------
# 让 kbuild 的 syncconfig 永远没有"新符号"可问。
# 只要 .config 里的配置在读取时被改动过(override), kconfig 就会 "Restart config"
# 并交互提问; CI 没有 stdin, 问到第一个 (NEW) 符号就 syncconfig Error 1。
# 这里在 OpenWrt 写完内核 .config 之后补一步 olddefconfig, 把所有符号一次性补全(默认值)。
# ---------------------------------------------------------------------------
python3 - <<'PY' || echo "  note: kernel-defaults.mk olddefconfig hook skipped"
p = "include/kernel-defaults.mk"
s = open(p).read()
if "ZeroWrt: olddefconfig" in s:
    print("  olddefconfig hook: already present")
else:
    add = ("\t# ZeroWrt: olddefconfig -- 补全内核符号, 避免 syncconfig 交互提问\n"
           "\t$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true\n")
    n = 0
    for name in ("Kernel/CompileModules/Default", "Kernel/CompileImage/Default"):
        head = "define %s\n" % name
        if head in s:
            s = s.replace(head, head + add, 1)
            n += 1
    if not n:
        raise SystemExit("  note: Kernel/Compile defines not found")
    open(p, "w").write(s)
    print("  olddefconfig hook: inserted into %d define(s)" % n)
PY

# BTF: 关掉 BTF 模块告警 + 跳过 struct module 尺寸校验
curl -fsS "$mirror/zerowrt/patch/kernel-6.12/btf/990-btf-silence-btf-module-warning-messages.patch" > "target/linux/generic/hack-6.12/990-btf-silence-btf-module-warning-messages.patch"
curl -fsS "$mirror/zerowrt/patch/kernel-6.12/btf/991-skip-struct-module-size-validation.patch" > "target/linux/generic/hack-6.12/991-skip-struct-module-size-validation.patch"
