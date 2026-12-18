#!/usr/bin/env bash
set -euo pipefail

# Usage: assert-manifest.sh <manifest> [package-list]
manifest="${1:?manifest path required}"
list="${2:-config/25-config-musl-x86_64}"
[[ -f "${manifest}" ]] || {
    echo "::error::manifest not found: ${manifest}"
    exit 1
}
[[ -f "${list}" ]] || {
    echo "::error::package list not found: ${list}"
    exit 1
}

missing=0
while IFS= read -r pkg; do
    [[ -z "${pkg}" || "${pkg}" == \#* || "${pkg}" == -* ]] && continue
    # ABI-suffixed names (libustream-openssl20201210) count as present.
    if ! grep -qE "^${pkg}([0-9]{6,})? " "${manifest}"; then
        echo "::error::manifest is missing package: ${pkg}"
        missing=1
    fi
done <"${list}"

while IFS= read -r pkg; do
    if [[ "${pkg}" == -* ]] && grep -qE "^${pkg#-}([0-9]{6,})? " "${manifest}"; then
        echo "::error::excluded package present in manifest: ${pkg#-}"
        missing=1
    fi
done <"${list}"

# Not in packages.txt (passed as a file), so assert it separately.
if ! grep -q '^zerowrt-ota-defaults ' "${manifest}"; then
    echo "::error::manifest is missing package: zerowrt-ota-defaults"
    missing=1
fi

# dnsmasq-full replaces dnsmasq; both present means the swap broke.
if grep -q '^dnsmasq ' "${manifest}"; then
    echo "::error::dnsmasq and dnsmasq-full coexist in manifest"
    missing=1
fi
((missing == 0)) || exit 1
echo "manifest assertion passed ($(wc -l <"${manifest}") packages in firmware)"
