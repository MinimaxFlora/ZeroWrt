#!/usr/bin/env python3
"""Build the zerowrt-ota-defaults package for one firmware image.

luci-app-ota needs two things baked into the image to work out of the
box: a default api_url pointing at the ZeroWrt Pages update index, and
/etc/ota/build.json build metadata so version comparison uses the build
date. Both are ZeroWrt-specific, so they ship as a tiny package built
here and passed to ImageBuilder as a local package file, instead of
teaching gh-action-imagebuilder about OTA.

The same build.json is also written next to the package as
ota-meta-<label>.json; the publish job feeds it to gen-ota-index.py so
the index build_date matches the image and a device never offers its
own release as an update.

Usage: make-ota-defaults.py <series> <version> <profile> <label> <out-dir>
Writes <out-dir>/zerowrt-ota-defaults.<ipk|apk> and
<out-dir>/ota-meta-<label>.json, prints the package path.
"""

import gzip
import io
import json
import shutil
import subprocess
import sys
import tarfile
import time
from pathlib import Path

PAGES_BASE = "https://minimaxflora.github.io/ZeroWrt"
PKG_NAME = "zerowrt-ota-defaults"
PKG_VERSION = "1.0.0-r1"


def build_files(series: str, version: str, profile: str, build_date: int):
    api_url = f"{PAGES_BASE}/openwrt-{series}.json"
    meta = {
        "dist": "ZeroWrt",
        "device": profile,
        "version": version,
        "build_date": build_date,
        "series": series,
    }
    # Only fill api_url when the user has not configured one, so an
    # upgrade never clobbers a custom index or mirror setting.
    defaults = (
        "#!/bin/sh\n"
        '[ -n "$(uci -q get ota.config.api_url)" ] || '
        f"uci -q set ota.config.api_url='{api_url}'\n"
        "uci -q commit ota\n"
        "exit 0\n"
    )
    files = {
        "etc/ota/build.json": (json.dumps(meta, indent=2) + "\n", 0o644),
        "etc/uci-defaults/90-luci-app-ota": (defaults, 0o755),
    }
    return meta, files


def tar_gz(members) -> bytes:
    buf = io.BytesIO()
    with gzip.GzipFile(fileobj=buf, mode="wb", mtime=0) as gz:
        with tarfile.open(fileobj=gz, mode="w") as tar:
            for name, data, mode in members:
                info = tarfile.TarInfo(name)
                info.size = len(data)
                info.mode = mode
                info.mtime = 0
                tar.addfile(info, io.BytesIO(data))
    return buf.getvalue()


def make_ipk(files, out: Path) -> None:
    control = (
        f"Package: {PKG_NAME}\n"
        f"Version: {PKG_VERSION}\n"
        "Architecture: all\n"
        "Depends: luci-app-ota\n"
        "Description: ZeroWrt OTA update defaults (index URL and build metadata)\n"
    )
    members = [
        ("./debian-binary", b"2.0\n", 0o644),
        ("./control.tar.gz", tar_gz([("./control", control.encode(), 0o644)]), 0o644),
        (
            "./data.tar.gz",
            tar_gz(
                [
                    (f"./{name}", text.encode(), mode)
                    for name, (text, mode) in sorted(files.items())
                ]
            ),
            0o644,
        ),
    ]
    out.write_bytes(tar_gz(members))


def make_apk(files, out: Path, work: Path) -> None:
    root = work / "root"
    for name, (text, mode) in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        path.chmod(mode)
    infos = [
        f"name:{PKG_NAME}",
        f"version:{PKG_VERSION}",
        "arch:noarch",
        "description:ZeroWrt OTA update defaults (index URL and build metadata)",
        "depends:luci-app-ota",
    ]
    apk = shutil.which("apk")
    if apk:
        cmd = [apk, "mkpkg"]
        for info in infos:
            cmd += ["--info", info]
        cmd += ["--files", str(root), "--output", str(out)]
        subprocess.run(cmd, check=True)
        return
    # Ubuntu runners have no apk-tools package matching OpenWrt's apk
    # format, so build in an Alpine container, whose apk is the same
    # upstream tool, instead of apt-installing an untested build.
    docker = shutil.which("docker")
    if not docker:
        raise SystemExit("error: neither apk nor docker found to build the apk package")
    out = out.resolve()
    inner = ["apk", "mkpkg"]
    for info in infos:
        inner += ["--info", info]
    inner += ["--files", "/rootfs", "--output", f"/out/{out.name}"]
    subprocess.run(
        [
            docker, "run", "--rm",
            "-v", f"{root.resolve()}:/rootfs:ro",
            "-v", f"{out.parent}:/out",
            "alpine:3.22",
            "sh", "-c",
            'name="$1"; shift; apk mkpkg "$@" && chmod 644 "/out/$name"',
            "sh", out.name,
            *inner[2:],
        ],
        check=True,
    )


def main() -> int:
    series, version, profile, label, out_dir = sys.argv[1:6]
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    meta, files = build_files(series, version, profile, int(time.time()))
    (out_dir / f"ota-meta-{label}.json").write_text(
        json.dumps(meta, indent=2) + "\n", encoding="utf-8"
    )
    if series.startswith("25"):
        package = out_dir / f"{PKG_NAME}.apk"
        make_apk(files, package, out_dir / "apk-work")
        shutil.rmtree(out_dir / "apk-work", ignore_errors=True)
    else:
        package = out_dir / f"{PKG_NAME}.ipk"
        make_ipk(files, package)
    print(package.resolve())
    return 0


if __name__ == "__main__":
    sys.exit(main())
