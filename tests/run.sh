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
{
    grep -Ev '^-' "${tmp}/packages.txt" | sed 's/$/ 1.0-r1/'
    echo "zerowrt-ota-defaults 1.0.0-r1"
} >"${tmp}/full.manifest"
check "assert-manifest accepts complete manifest" 0 \
    bash scripts/assert-manifest.sh "${tmp}/full.manifest" "${tmp}/packages.txt"
grep -v '^luci-app-nikki ' "${tmp}/full.manifest" >"${tmp}/missing.manifest"
check "assert-manifest rejects missing package" 1 \
    bash scripts/assert-manifest.sh "${tmp}/missing.manifest" "${tmp}/packages.txt"
grep -v '^zerowrt-ota-defaults ' "${tmp}/full.manifest" >"${tmp}/nodefaults.manifest"
check "assert-manifest rejects missing ota defaults" 1 \
    bash scripts/assert-manifest.sh "${tmp}/nodefaults.manifest" "${tmp}/packages.txt"
{
    cat "${tmp}/full.manifest"
    echo "dnsmasq 2.90-r1"
} >"${tmp}/both.manifest"
check "assert-manifest rejects dnsmasq coexistence" 1 \
    bash scripts/assert-manifest.sh "${tmp}/both.manifest" "${tmp}/packages.txt"

echo "abc123  zerowrt-25.12.6-x86-64-generic-squashfs-combined.img.gz" >"${tmp}/sums"
notes="$(bash scripts/release-notes.sh 25.12.6 "${tmp}/sums")"
for needle in "ZeroWrt v25.12.6" "10.0.0.1" "abc123" "OTA 在线更新" "AP Modem" "RTP2HTTPD" "WebDAV" "VLMCSd" "DAE Universe" "AirConnect"; do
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
        luci-i18n-daeuniverse-zh-cn luci-i18n-airconnect-zh-cn \
        luci-app-ota luci-app-ap-modem luci-app-rtp2httpd luci-app-webdav \
        luci-app-vlmcsd rtp2httpd vlmcsd luci-i18n-ota-zh-cn \
        luci-i18n-ap-modem-zh-cn luci-i18n-rtp2httpd-zh-cn \
        luci-i18n-webdav-zh-cn luci-i18n-vlmcsd-zh-cn; do
        grep -qx "${pkg}" <<<"${pkgs}" || common_missing="${common_missing} ${pkg}"
    done
done
if [[ -z "${common_missing}" ]]; then
    echo "ok - common packages present in all series/arch sets"
else
    echo "FAIL - common packages missing:${common_missing}"
    fail=1
fi

# OTA index generator: schema 2, x86 bios/efi keys, build_date from metadata.
mkdir -p "${tmp}/dist"
for label in x86-64 rockchip-r2s rockchip-r4s rockchip-r5s rockchip-r76s; do
    printf '{"build_date": 1700000000, "target": "x86/64"}\n' >"${tmp}/dist/ota-meta-${label}.json"
done
for f in x86-64-generic-squashfs-combined.img.gz x86-64-generic-squashfs-combined-efi.img.gz \
    rockchip-armv8-friendlyarm_nanopi-r2s-squashfs-sysupgrade.img.gz \
    rockchip-armv8-friendlyarm_nanopi-r4s-squashfs-sysupgrade.img.gz \
    rockchip-armv8-friendlyarm_nanopi-r5s-squashfs-sysupgrade.img.gz \
    rockchip-armv8-friendlyarm_nanopi-r76s-squashfs-sysupgrade.img.gz; do
    echo "image ${f}" >"${tmp}/dist/zerowrt-25.12.6-${f}"
done
check "gen-ota-index writes schema 2 index" 0 \
    python3 scripts/gen-ota-index.py 25.12 25.12.6 "${tmp}/dist" \
    "https://github.com/MinimaxFlora/ZeroWrt/releases/download/v25.12.6"
if python3 - "${tmp}/dist/openwrt-25.12.json" <<'PYEOF'; then
import json, sys
index = json.load(open(sys.argv[1], encoding="utf-8"))
assert index["schema"] == 2
devices = index["devices"]
for key in ("x86_64+bios", "x86_64+efi", "x86_64", "friendlyarm_nanopi-r2s",
            "friendlyarm_nanopi-r76s"):
    entry = devices[key]
    assert entry["build_date"] == 1700000000, key
    assert len(entry["sha256"]) == 64 and entry["size"] > 0, key
    assert entry["url"].startswith("https://github.com/"), key
PYEOF
    echo "ok - ota index device keys and metadata"
else
    echo "FAIL - ota index device keys and metadata"
    fail=1
fi
check "gen-ota-index rejects unknown series" 1 \
    python3 scripts/gen-ota-index.py 23.05 23.05.0 "${tmp}/dist" "https://example.invalid"

# OTA defaults package: ipk carries build.json and the api_url default.
check "make-ota-defaults writes ipk" 0 \
    python3 scripts/make-ota-defaults.py 24.10 24.10.8 generic x86-64 "${tmp}/ota"
if python3 - "${tmp}/ota" <<'PYEOF'; then
import io, json, sys, tarfile
from pathlib import Path
out = Path(sys.argv[1])
meta = json.load(open(out / "ota-meta-x86-64.json", encoding="utf-8"))
assert meta["device"] == "generic" and meta["build_date"] > 0
outer = tarfile.open(out / "zerowrt-ota-defaults.ipk")
data = tarfile.open(fileobj=io.BytesIO(outer.extractfile("./data.tar.gz").read()))
names = data.getnames()
assert "./etc/ota/build.json" in names
defaults = data.extractfile("./etc/uci-defaults/90-luci-app-ota").read().decode()
assert "https://ota.tatalvpai.vip/openwrt-24.10.json" in defaults
PYEOF
    echo "ok - ota defaults ipk contents"
else
    echo "FAIL - ota defaults ipk contents"
    fail=1
fi

# Pages index collection falls back to the newest release that actually
# has an index asset, instead of serving an empty index when the latest
# point release has not been rebuilt yet.
mkdir -p "${tmp}/bin" "${tmp}/site"
cat >"${tmp}/bin/gh" <<'GHEOF'
#!/usr/bin/env bash
if [[ "$1 $2" == "release list" ]]; then
    printf '%s\n' v25.12.7 v25.12.6 v24.10.9 v24.10.8
    exit 0
fi
if [[ "$1 $2" == "release download" ]]; then
    tag="$3"; dir=""; pattern=""
    shift 3
    while (($#)); do
        case "$1" in
        --pattern) pattern="$2"; shift 2 ;;
        --dir) dir="$2"; shift 2 ;;
        *) shift ;;
        esac
    done
    case "${tag}" in
    v25.12.6 | v24.10.8)
        printf '{"schema": 2, "from": "%s"}\n' "${tag}" >"${dir}/${pattern}"
        ;;
    *) exit 1 ;;
    esac
    exit 0
fi
exit 1
GHEOF
chmod +x "${tmp}/bin/gh"
check "collect-ota-index falls back to existing release" 0 \
    env PATH="${tmp}/bin:${PATH}" bash scripts/collect-ota-index.sh "${tmp}/site"
if grep -q '"from": "v25.12.6"' "${tmp}/site/openwrt-25.12.json" &&
    grep -q '"from": "v24.10.8"' "${tmp}/site/openwrt-24.10.json"; then
    echo "ok - collect-ota-index fallback contents"
else
    echo "FAIL - collect-ota-index fallback contents"
    fail=1
fi

# apk defaults package is built in an Alpine container when no local apk.
cat >"${tmp}/bin/docker" <<'DKEOF'
#!/usr/bin/env bash
echo "$@" >"${DOCKER_LOG}"
out=""
prev=""
for arg in "$@"; do
    [[ "${prev}" == "-v" && "${arg}" == *":/out" ]] && out="${arg%:/out}"
    prev="${arg}"
done
touch "${out}/zerowrt-ota-defaults.apk"
DKEOF
chmod +x "${tmp}/bin/docker"
if ! command -v apk >/dev/null; then
    check "make-ota-defaults writes apk via Alpine container" 0 \
        env PATH="${tmp}/bin:${PATH}" DOCKER_LOG="${tmp}/docker.log" \
        python3 scripts/make-ota-defaults.py 25.12 25.12.6 generic x86-64 "${tmp}/ota-apk"
    if grep -q "alpine:3.22" "${tmp}/docker.log" &&
        grep -q "mkpkg" "${tmp}/docker.log" &&
        [[ -f "${tmp}/ota-apk/zerowrt-ota-defaults.apk" ]]; then
        echo "ok - ota defaults apk container invocation"
    else
        echo "FAIL - ota defaults apk container invocation"
        fail=1
    fi
fi

exit "${fail}"
