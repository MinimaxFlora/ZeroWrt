#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0
check() { # name, expected-exit, command...
    local name="$1" want="$2"
    shift 2
    local got=0
    "$@" >/dev/null 2>&1 || got=$?
    if [[ "${got}" == "${want}" ]]; then
        echo "ok - ${name}"
    else
        echo "FAIL - ${name} (exit ${got}, want ${want})"
        fail=1
    fi
}

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

bash scripts/packages-for.sh 25.12 x86-64 >"${tmp}/packages.txt"
grep -Ev '^-' "${tmp}/packages.txt" | sed 's/$/ 1.0-r1/' >"${tmp}/full.manifest"
check "assert-manifest accepts complete manifest" 0 \
    bash scripts/assert-manifest.sh "${tmp}/full.manifest" "${tmp}/packages.txt"
grep -v '^luci-app-nikki ' "${tmp}/full.manifest" >"${tmp}/missing.manifest"
check "assert-manifest rejects missing package" 1 \
    bash scripts/assert-manifest.sh "${tmp}/missing.manifest" "${tmp}/packages.txt"
{
    cat "${tmp}/full.manifest"
    echo "dnsmasq 2.90-r1"
} >"${tmp}/both.manifest"
check "assert-manifest rejects dnsmasq coexistence" 1 \
    bash scripts/assert-manifest.sh "${tmp}/both.manifest" "${tmp}/packages.txt"

echo "abc123  zerowrt-25.12.6-x86-64-generic-squashfs-combined.img.gz" >"${tmp}/sums"
notes="$(bash scripts/release-notes.sh 25.12.6 "${tmp}/sums")"
for needle in "ZeroWrt v25.12.6" "10.0.0.1" "abc123"; do
    if grep -qF "${needle}" <<<"${notes}"; then
        echo "ok - release notes contain ${needle}"
    else
        echo "FAIL - release notes missing ${needle}"
        fail=1
    fi
done

dupes=""
for series in 24.10 25.12; do
    for arch in x86-64 rockchip-armv8; do
        d="$(bash scripts/packages-for.sh "${series}" "${arch}" | sort | uniq -d)"
        [[ -z "${d}" ]] || dupes="${dupes} ${series}/${arch}:${d}"
    done
done
if [[ -z "${dupes}" ]]; then
    echo "ok - package list has no duplicates"
else
    echo "FAIL - duplicate packages: ${dupes}"
    fail=1
fi

pkgs24_rock="$(bash scripts/packages-for.sh 24.10 rockchip-armv8)"
pkgs24_x86="$(bash scripts/packages-for.sh 24.10 x86-64)"
pkgs25_rock="$(bash scripts/packages-for.sh 25.12 rockchip-armv8)"
pkgs25_x86="$(bash scripts/packages-for.sh 25.12 x86-64)"
if grep -qx "kmod-hwmon-pwmfan" <<<"${pkgs24_rock}" &&
    grep -qx "kmod-hwmon-pwmfan" <<<"${pkgs25_rock}" &&
    ! grep -qE "^(ddns-scripts-aliyun|kmod-tcp-bbr3|kmod-igc)$" <<<"${pkgs24_rock}" &&
    ! grep -qx "ddns-scripts-aliyun" <<<"${pkgs24_x86}" &&
    grep -qx "ddns-scripts-aliyun" <<<"${pkgs25_rock}" &&
    grep -qx "ddns-scripts-aliyun" <<<"${pkgs25_x86}" &&
    grep -qx "kmod-tcp-bbr3" <<<"${pkgs24_x86}" &&
    grep -qx "kmod-tcp-bbr3" <<<"${pkgs25_x86}" &&
    grep -qx "kmod-igc" <<<"${pkgs25_x86}" &&
    ! grep -qx "kmod-hwmon-pwmfan" <<<"${pkgs25_x86}" &&
    grep -qx "kmod-tcp-bbr" <<<"${pkgs24_rock}" &&
    grep -qx "kmod-tcp-bbr" <<<"${pkgs25_rock}" &&
    grep -qx -- "-kmod-tcp-bbr" <<<"${pkgs24_x86}" &&
    grep -qx -- "-kmod-tcp-bbr" <<<"${pkgs25_x86}" &&
    ! grep -qx "kmod-tcp-bbr" <<<"${pkgs24_x86}" &&
    ! grep -qx "kmod-tcp-bbr" <<<"${pkgs25_x86}"; then
    echo "ok - packages-for splits 24/25 and x86/rockchip sets"
else
    echo "FAIL - packages-for series/arch split"
    fail=1
fi
check "packages-for rejects unknown series" 1 bash scripts/packages-for.sh 23.05 x86-64

common_missing=""
for pkgs in "${pkgs24_rock}" "${pkgs24_x86}" "${pkgs25_rock}" "${pkgs25_x86}"; do
    for pkg in luci-app-daeuniverse vmlinux-btf luci-app-airconnect zram-swap \
        ethtool kmod-fs-f2fs luci-proto-wireguard qrencode kmod-usb-net-rndis \
        kmod-usb-net-ipheth usbmuxd kmod-usb-net-cdc-ether \
        luci-i18n-daeuniverse-zh-cn luci-i18n-airconnect-zh-cn; do
        grep -qx "${pkg}" <<<"${pkgs}" || common_missing="${common_missing} ${pkg}"
    done
done
if [[ -z "${common_missing}" ]]; then
    echo "ok - common packages present in all series/arch sets"
else
    echo "FAIL - common packages missing:${common_missing}"
    fail=1
fi

exit "${fail}"
