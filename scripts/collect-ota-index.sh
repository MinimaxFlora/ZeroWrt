#!/usr/bin/env bash
set -euo pipefail

# Usage: collect-ota-index.sh <site-dir>
# Copies the newest existing release index of each series into the site
# dir. Falling back to older releases matters when upstream ships a new
# point release before ZeroWrt has rebuilt: serving the previous index
# keeps OTA working, while an empty index would hide every update.
site="${1:?site dir required}"
mkdir -p "${site}"
for series in 24.10 25.12; do
    found=""
    while IFS= read -r tag; do
        [[ "${tag}" =~ ^v${series//./\\.}\.[0-9]+$ ]] || continue
        if gh release download "${tag}" \
            --pattern "openwrt-${series}.json" --dir "${site}" --clobber 2>/dev/null; then
            echo "openwrt-${series}.json from release ${tag}"
            found=1
            break
        fi
    done < <(gh release list --limit 100 --json tagName --jq '.[].tagName' | sort -Vr)
    if [[ -z "${found}" ]]; then
        # Before the first OTA-enabled release exists there is no index
        # asset yet; serve an empty schema 2 index so the firmware
        # default URL already resolves.
        printf '{"schema": 2, "dist": "ZeroWrt", "series": "%s", "devices": {}}\n' \
            "${series}" >"${site}/openwrt-${series}.json"
        echo "openwrt-${series}.json: no release index yet, empty placeholder"
    fi
    python3 -c "import json,sys; d=json.load(open(sys.argv[1])); assert d['schema']==2" \
        "${site}/openwrt-${series}.json"
done
ls -lh "${site}"
