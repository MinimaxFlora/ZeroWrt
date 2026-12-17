# Architecture

## Overview

ZeroWrt is a thin, declarative layer over
[gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder):
this repository declares *what* the ZeroWrt firmware contains
(`config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>`, defaults in the workflow), the action knows *how* to
build it (official ImageBuilder, feed import, first-boot provisioning).

```
GitHub Actions (build.yml)
  ├─ scripts/detect-version.sh ──► downloads.openwrt.org (.versions.json → listing fallback)
  ├─ gh release view v<version> ──► exists? stop (idempotent daily schedule)
  ├─ config/25-config-musl-x86_64 ──► scripts/packages-for.sh (per series/arch set)
  ├─ MinimaxFlora/gh-action-imagebuilder@v8.4
  │     ├─ official ImageBuilder tarball (sha256-verified, cached)
  │     ├─ sparse-clone openwrt_helloworld + openwrt_package opkg branches
  │     │    (directory matching the series/arch being built)
  │     ├─ first-boot defaults: LAN 10.0.0.1, root password hash, nginx, feeds + key
  │     └─ make image PROFILE=<generic|friendlyarm_nanopi-*>
  ├─ scripts/assert-manifest.sh ──► every expected package present?
  ├─ scripts/make-ota-defaults.py ──► zerowrt-ota-defaults package (OTA index URL + build metadata)
  ├─ gh release create v<version> ──► zerowrt-<version>-*.img.gz + manifest + sha256sums + openwrt-<series>.json
  └─ pages.yml ──► minimaxflora.github.io/ZeroWrt/openwrt-<series>.json (luci-app-ota index)
```

## Design decisions

- **Version detection, not pinning.** Point releases (25.12.6 → 25.12.7) need
  no commit here; the daily schedule picks them up. The series (24.10 and
  25.12) are pinned in the workflow matrix and adopted deliberately, since
  each series has its own feed directories and package-manager format
  (opkg on 24.10, apk on 25.12).
- **Idempotent release.** The existence check runs before the expensive
  build, so schedule/push triggers are cheap no-ops when nothing changed.
  A manual dispatch is the escape hatch for rebuilding the same version:
  it always builds, and publish deletes the old release + tag before
  recreating them, so no force option needs ticking.
- **Assertion over trust.** ImageBuilder/apk can silently skip or fail in
  ways that still produce an image; the manifest assertion turns "package
  missing" into a red build instead of a broken router.
- **Asset renaming.** Upstream names (`openwrt-25.12.6-x86-64-…`) become
  `zerowrt-25.12.6-x86-64-…` so downloads are unambiguous; the manifest and
  `sha256sums.txt` travel with the images.
- **Pinned builder.** `gh-action-imagebuilder@v8.4` is pinned so a builder
  change cannot silently alter the firmware; bump deliberately (Dependabot
  proposes it weekly).

- **OTA updates stay in this repository.** `luci-app-ota` needs a default
  index URL and `/etc/ota/build.json` metadata inside the image; both are
  ZeroWrt-specific, so `scripts/make-ota-defaults.py` builds a tiny local
  package passed to ImageBuilder as a file, keeping gh-action-imagebuilder
  generic. The publish job generates `openwrt-<series>.json` (schema 2)
  from the same metadata, and `pages.yml` serves it from this repository's
  own GitHub Pages site.
