#!/usr/bin/env bash
set -euo pipefail

# Usage: packages-for.sh <series> <arch>
# Series-specific lists keep packages that exist in only one series
# (for example ddns-scripts-aliyun on 25.12) out of the other series.
series="${1:?series required}"
arch="${2:?arch required}"
cd "$(dirname "$0")/.."

case "${series}" in
24.10) prefix="24" ;;
25.12) prefix="25" ;;
*)
    echo "unknown series: ${series}" >&2
    exit 1
    ;;
esac

case "${arch}" in
x86-64) list="config/${prefix}-config-musl-x86_64" ;;
rockchip-armv8) list="config/${prefix}-config-musl-rockchip" ;;
*)
    echo "unknown arch: ${arch}" >&2
    exit 1
    ;;
esac

# An arch exclusion (e.g. x86_64 -kmod-tcp-bbr for BBRv3) overrides the
# common inclusion, so ImageBuilder never sees both forms of one package.
grep -hEv '^(#|$)' "config/${prefix}-config-common" "${list}" | awk '
    { lines[++n] = $0; if ($0 ~ /^-/) excluded[substr($0, 2)] = 1 }
    END { for (i = 1; i <= n; i++) if (lines[i] ~ /^-/ || !(lines[i] in excluded)) print lines[i] }
'
