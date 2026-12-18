#!/usr/bin/env bash
set -euo pipefail

# Usage: detect-version.sh [series]   (default: 25.12)
# Series are adopted deliberately in the workflow matrix, never here.
SERIES="${1:-25.12}"
DL="https://downloads.openwrt.org"

from_json() {
    curl -fsS --connect-timeout 15 --retry 3 --retry-delay 3 "${DL}/.versions.json" 2>/dev/null |
        python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin).get("versions_list") or []))' 2>/dev/null |
        grep -E "^${SERIES}\.[0-9]+$" | sort -V | tail -1 || true
}

from_listing() {
    curl -fsS --connect-timeout 15 --retry 3 --retry-delay 3 "${DL}/releases/" 2>/dev/null |
        grep -oE "${SERIES}\.[0-9]+" | sort -uV | tail -1 || true
}

version="$(from_json)"
[[ -n "${version}" ]] || version="$(from_listing)"
[[ "${version}" =~ ^${SERIES}\.[0-9]+$ ]] || {
    echo "::error::cannot detect latest ${SERIES}.x release" >&2
    exit 1
}
echo "${version}"
