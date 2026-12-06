# Release

## Artifact list

Pushed to a release (tag defaults to `X86_64`; snapshot uses `X86_64-snapshot`):

```
zerowrt-x86-64-generic-squashfs-combined-efi.img.gz    main image, UEFI boot + squashfs
zerowrt-x86-64-generic-squashfs-combined.img.gz        legacy BIOS + squashfs
zerowrt-x86-64-generic-squashfs-rootfs.img.gz          rootfs only
zerowrt-x86-64-generic-ext4-combined-efi.img.gz        UEFI + ext4
zerowrt-x86-64-generic-ext4-combined.img.gz            legacy BIOS + ext4
zerowrt-x86-64-generic-ext4-rootfs.img.gz              rootfs only
zerowrt-x86-64-generic-kernel.bin                      bare kernel (PXE / custom boot)
zerowrt-x86-64-generic.manifest                        package list
build.config                                           OpenWrt .config
profiles.json                                          device/image metadata
sha256sums.txt                                         image hashes
ota.json                                               OTA index (schema 2)
ota-meta.json                                          version metadata for this build
```

## Naming rules

OpenWrt produces `openwrt-25.12.6-x86-64-generic-*`; the workflow's `Prepare firmware files` strips
the `openwrt-<version>-` prefix and adds `zerowrt-`:

```
openwrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz
        └──────┬──────┘
               ↓ strip
        x86-64-generic-squashfs-combined-efi.img.gz
               ↓ add prefix
zerowrt-x86-64-generic-squashfs-combined-efi.img.gz
```

This keeps the install command in the release notes, the file names in the OTA index and historical
versions consistent.

## Release flow (workflow)

```
Compile OpenWrt
  ↓
Prepare firmware files     # rename + collect manifest/build.config/profiles.json + sha256sums.txt
  ↓
Generate OTA index         # gen_ota_index.py --dir rom --merge $OTA_INDEX_URL
  ↓
Create release notes       # info/release-body.md
  ↓
Upload package build logs  # always, helps troubleshooting
  ↓
Upload artifact            # rom/* + info/*
  ↓
ncipollo/release-action    # replacesArtifacts: true (overwrites same-name assets)
```

## Install (write to disk)

```bash
gunzip -c zerowrt-x86-64-generic-squashfs-combined-efi.img.gz \
  | sudo dd of=/dev/sdX bs=4M status=progress
```

- On a UEFI machine use the `-efi` image; `-combined` is legacy BIOS
- Verify with the attached `sha256sums.txt`

## Default login

- Address: `http://10.0.0.1` (the `LAN` parameter can change it)
- root password: `password` (the `ROOT_PASSWORD` parameter can change it)
- **Change the password right after flashing**

## Version and tag

| Input | Behavior |
| --- | --- |
| `version=release` | Source uses the newest `v25.12.x` tag; the release tag defaults to `X86_64` |
| `version=snapshot-25.12` | Source uses the `openwrt-25.12` branch; the release tag defaults to `X86_64-snapshot` |
| `release_tag` set | Overrides the defaults above |

The build script also writes `source_rev` (`git describe`) into the release notes, to make it easy
to compare against the source version.

## Scheduled build

```yaml
schedule:
  - cron: '0 18 * * 5'    # every Friday 18:00 UTC = Saturday 02:00 Beijing time
```

## Rollback

`replacesArtifacts: true` means an asset with the same file name is overwritten; historical images
are not kept. To keep history, use `release_tag` to pick a different tag (with a date, for example).

## kmod-snapshot (kernel modules)

Besides the firmware, a fixed rolling release is published:

```
tag:  kmod-snapshot          (prerelease, overwritten every time)
asset: x86_64-<kernel version>-<vermagic>-r1.tar.gz
```

It contains this build's `bin/targets/x86/64/packages` directory (with the rtl88xx firmware packages
added and the index re-signed with `kmod-sign`), synced by
[openwrt_core](https://github.com/MinimaxFlora/openwrt_core) to <https://kmod.tatalvpai.vip/>. See
[`kmods.md`](kmods.md) for details.

## Automatic triggers after the build

Two `peter-evans/repository-dispatch` steps (`secrets.workflow_token`):

```yaml
- uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/openwrt_core     # kmods sync
    event-type: sync

- uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/Zerowrt-Website  # OTA index refresh
    event-type: sync
```

> `repository_dispatch` appears in the workflow list only after about **3 minutes** (the API returns
> 204 immediately); this is not a failure and needs no fallback polling.
