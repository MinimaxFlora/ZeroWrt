# Kernel module (kmods) feed

A kmod package in the firmware loads only when the **kernel version + vermagic** match exactly. The official `targets` feed only provides
kmods for the official kernel, so a self-compiled kernel (BBRv3 / LRNG / BTF / clang LTO and other patches) cannot install any
kmod. Each build therefore publishes its own kmod directory as a standalone apk feed.

The chain has four stages:

```
build  →  kmod-snapshot release  →  openwrt_core sync  →  kmod.tatalvpai.vip
          (ZeroWrt)                   (kmod branch)         (Pages)
```

## 1. Directory name = `<kernel version>~<vermagic>-r1`

The kernel package version in OpenWrt is decided by `package/kernel/linux/Makefile`:

```make
VERSION:=$(LINUX_VERSION)~$(LINUX_VERMAGIC)-r$(LINUX_RELEASE)
```

`LINUX_VERMAGIC` comes from `.vermagic` in the kernel tree. `zerowrt/scripts/01-prepare_base-mainline.sh`
fixes it before the build as follows:

```bash
grep HASH target/linux/generic/kernel-6.12 \
  | awk -F'HASH-' '{print $2}' | awk '{print $1}' \
  | md5sum | awk '{print $1}' > .vermagic
```

`kernel-defaults.mk` copies `$(TOPDIR)/.vermagic` into the kernel build directory, so:

- kernel package version = `6.12.112~<that md5 string>-r1`
- `kmodpkg_name` in `build.sh` uses the same formula, so the two always agree

This is also why `default-settings` can assemble the feed URL straight from `grep kernel /etc/apk/world`.

## 2. Packaging and signing

At the end of `build.sh` (skipped when `NO_KMOD=y`):

```bash
kmod_hash=$(grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}')
kmodpkg_name="${kernel_version}~${kmod_hash}-r1"

cp -a bin/targets/x86/64/packages "$kmodpkg_name"
rm -f "$kmodpkg_name"/Packages*
for f in bin/packages/x86_64/base/rtl88*a-firmware*.apk; do
    [ -e "$f" ] && cp -a "$f" "$kmodpkg_name"/
done

bash kmod-sign "$kmodpkg_name"
kmod_archive="x86_64-${kernel_version}-${kmod_hash}-r1.tar.gz"
tar zcf "$kmod_archive" "$kmodpkg_name"
```

Why the index is signed again: the `rtl88xx` firmware packages are added to the directory afterwards, so the `packages.adb` that
OpenWrt generated is already stale and must be rebuilt. `kmod-sign` is sbwml's original script, and it does this:

```bash
apk mkndx --root "$TOP" --keys-dir "$TOP" --allow-untrusted \
    --sign "$TOP/private-key.pem" --output packages.adb *.apk
apk adbdump --format json | "$TOP/scripts/make-index-json.py" -f apk -a "$ARCH_PACKAGES" - > index.json
```

It uses **OpenWrt's own apk tooling**, so no extra signing program is needed.

### Keys

`zerowrt/patch/key.tar.gz` holds three things:

| File | Purpose |
| --- | --- |
| `kmod-sign` | script that rebuilds and signs the index |
| `private-key.pem` | private key for signing (EC P-256) |
| `public-key.pem` | matching public key, shipped in the firmware under `/etc/apk/keys/` |

After cloning the source, `build.sh` extracts it into the source tree root:

```bash
curl -fsS "$mirror/zerowrt/patch/key.tar.gz" -o key.tar.gz
tar zxf key.tar.gz && rm -f key.tar.gz
```

**This key is the same one used by the addon feed (opkg.tatalvpai.vip)**, so:

- the firmware needs only one `/etc/apk/keys/public-key.pem`
- `build.sh` writes `CONFIG_SIGNED_PACKAGES=y` into `.config` automatically (provided `private-key.pem` was extracted)

> Note: apk signs only the **index**; an individual `.apk` carries no signature. This matches what `core.cooluc.com` does
> (`apk verify` on his packages also reports `UNTRUSTED`); the client trusts the index, and packages are verified by the hash inside it.

## 3. Release

The `Upload kmods to kmod-snapshot` step in `build-release.yml` operates the release directly with `gh`:

```bash
# delete all x86_64-*.tar.gz on kmod-snapshot first, then upload this build's (--clobber as fallback)
gh release view kmod-snapshot --repo "$GITHUB_REPOSITORY" --json assets --jq '.assets[].name' \
  | grep -E '^x86_64-.*\.tar\.gz$' | xargs -r -n1 gh release delete-asset kmod-snapshot -y
gh release upload kmod-snapshot "$build_dir"/openwrt/x86_64-*.tar.gz --clobber
```

Only the archive for the current kernel is kept: every run deletes all `x86_64-*.tar.gz` in `kmod-snapshot` first, then uploads the current one.

**The archive name must not contain `~`**: GitHub rewrites `~` to `.` when uploading release assets, so the original file name and the actual asset name
disagree: the asset cannot be deleted by name, and uploading the same name again reports `already_exists`. The directory name therefore stays
`<kernel version>~<vermagic>-r1` (it must match the kernel package version), while the archive is named
`x86_64-<kernel version>-<vermagic>-r1.tar.gz`.

## 4. Sync and the publishing site

`openwrt_core.yml` in `MinimaxFlora/openwrt_core`:

```yaml
on:
  workflow_dispatch:
  repository_dispatch:
    types: [sync]
```

Flow: download `x86_64-*.tar.gz` from `kmod-snapshot` → extract into `25.12/targets/x86/64/` →
check each directory for `packages.adb` → `generate_index.py` generates a Caddy-style listing page →
force-push the `kmod` branch.

Public site address: **https://kmod.tatalvpai.vip/**

- the branch content is served by GitHub Pages (default Pages domain `minimaxflora.github.io/openwrt_core`)
- a Cloudflare Worker proxies `kmod.tatalvpai.vip/*` to that Pages address

Why a Worker: GitHub Pages cannot issue a certificate for `kmod.tatalvpai.vip` (it stays stuck at
`authorization_created`; with a different hostname it is issued in 30 seconds), so Cloudflare has to front it with its own certificate.

Directory layout:

```
/
├─ 25.12/
│  └─ targets/x86/64/
│     └─ 6.12.112~<vermagic>-r1/
│        ├─ packages.adb        ← signed index (apk reads this)
│        ├─ index.json          ← used by make-index-json
│        └─ *.apk
└─ favicon.ico
```

## 5. How the firmware consumes it

`zzz-default-settings` in `default-settings`:

```sh
sed -i '/targets/d' /etc/apk/repositories.d/distfeeds.list
echo "https://kmod.tatalvpai.vip/25.12/targets/x86/64/$(grep kernel /etc/apk/world | awk -F= '{print $2}')/packages.adb" >> /etc/apk/repositories.d/distfeeds.list

# extra packages
echo "https://opkg.tatalvpai.vip/openwrt-25.12/$(cat /etc/apk/arch)/packages.adb" >> "$distfeeds"
```

`grep kernel /etc/apk/world` yields `6.12.112~<vermagic>-r1`, which is exactly the directory name, so the URL always resolves.

> ⚠️ These two lines are hardcoded for **x86/64**: `default-settings` only serves x86_64 firmware. If an
> arm firmware is produced later, `sed -i '/targets/d'` would delete the official targets feed and replace it with a nonexistent x86 path,
> so `<target>/<subtarget>` must be changed as well and `build.sh` must produce the matching kmod packages.

## 6. Verification

```bash
# index signature (using the addon feed's public key)
curl -fsSLo /tmp/pub.pem https://opkg.tatalvpai.vip/key-build.pem
mkdir -p /tmp/k && cp /tmp/pub.pem /tmp/k/
curl -fsSLo /tmp/packages.adb "https://kmod.tatalvpai.vip/25.12/targets/x86/64/<dir>/packages.adb"
apk verify --keys-dir /tmp/k /tmp/packages.adb        # -> OK

# package count
apk adbdump /tmp/packages.adb | grep -c '^  - name:'

# whether the directory name equals the kernel version in the firmware
grep '^kernel=' /etc/apk/world
```

## Common problems

| Symptom | Cause |
| --- | --- |
| build log shows `kmods: skipped` | no `private-key.pem` (key.tar.gz was not delivered) or `NO_KMOD=y` |
| `kmod-sign failed` | no `.apk` in the directory (`CONFIG_ALL_KMODS` not selected), or the apk tool is missing |
| the site returns 404 | the `openwrt_core` sync has not run yet, or that kernel directory was replaced by a newer build |
| `apk add` says the package cannot be found | the kernel version in the firmware and the feed directory disagree (kernel changed, old firmware used) |
