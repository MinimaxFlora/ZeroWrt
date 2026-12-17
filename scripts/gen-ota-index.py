#!/usr/bin/env python3
"""Generate the luci-app-ota update index for one ZeroWrt series.

Reads the staged release assets in dist/ plus the per-device OTA build
metadata (ota-meta-<label>.json, embedded into each image by
scripts/make-ota-defaults.py) and writes openwrt-<series>.json in the schema 2
format luci-app-ota expects. The index build_date comes from the image
metadata, never from the release time, so a device running this release
does not offer itself as an update.

Usage: gen-ota-index.py <series> <version> <dist-dir> <release-base-url>
"""

import hashlib
import json
import sys
import time
from pathlib import Path

# label -> (index keys, image filename suffix, display label, variant)
DEVICES = {
    "x86-64": [
        (["x86_64+bios", "x86_64"], "x86-64-generic-squashfs-combined.img.gz", "x86-64 (BIOS)", "bios"),
        (["x86_64+efi"], "x86-64-generic-squashfs-combined-efi.img.gz", "x86-64 (UEFI)", "efi"),
    ],
    "rockchip-r2s": [(["friendlyarm_nanopi-r2s"], "rockchip-armv8-friendlyarm_nanopi-r2s-squashfs-sysupgrade.img.gz", "NanoPi R2S", "")],
    "rockchip-r4s": [(["friendlyarm_nanopi-r4s"], "rockchip-armv8-friendlyarm_nanopi-r4s-squashfs-sysupgrade.img.gz", "NanoPi R4S", "")],
    "rockchip-r5s": [(["friendlyarm_nanopi-r5s"], "rockchip-armv8-friendlyarm_nanopi-r5s-squashfs-sysupgrade.img.gz", "NanoPi R5S", "")],
    "rockchip-r76s": [(["friendlyarm_nanopi-r76s"], "rockchip-armv8-friendlyarm_nanopi-r76s-squashfs-sysupgrade.img.gz", "NanoPi R76S", "")],
}
# Official 24.10 has no R76S profile.
SERIES_LABELS = {
    "24.10": ["x86-64", "rockchip-r2s", "rockchip-r4s", "rockchip-r5s"],
    "25.12": ["x86-64", "rockchip-r2s", "rockchip-r4s", "rockchip-r5s", "rockchip-r76s"],
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    series, version, dist, base_url = sys.argv[1:5]
    dist = Path(dist)
    if series not in SERIES_LABELS:
        print(f"error: unknown series {series}", file=sys.stderr)
        return 1
    devices = {}
    for label in SERIES_LABELS[series]:
        meta_path = dist / f"ota-meta-{label}.json"
        if not meta_path.exists():
            print(f"error: missing {meta_path}", file=sys.stderr)
            return 1
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
        for keys, suffix, display, variant in DEVICES[label]:
            name = f"zerowrt-{version}-{suffix}"
            image = dist / name
            if not image.exists():
                print(f"error: missing image {image}", file=sys.stderr)
                return 1
            entry = {
                "version": version,
                "build_date": int(meta["build_date"]),
                "url": f"{base_url.rstrip('/')}/{name}",
                "sha256": sha256(image),
                "size": image.stat().st_size,
                "file": name,
                "target": meta.get("target", ""),
                "device": keys[0],
                "label": display,
                "changelog": f"## ZeroWrt v{version}\n\nOpenWrt {version} firmware for {display}.",
            }
            if variant:
                entry["variant"] = variant
            for key in keys:
                devices[key] = entry
    index = {
        "schema": 2,
        "generated": int(time.time()),
        "dist": "ZeroWrt",
        "series": series,
        "version": version,
        "devices": devices,
    }
    out = dist / f"openwrt-{series}.json"
    out.write_text(json.dumps(index, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"wrote {out} with {len(devices)} device keys")
    return 0


if __name__ == "__main__":
    sys.exit(main())
