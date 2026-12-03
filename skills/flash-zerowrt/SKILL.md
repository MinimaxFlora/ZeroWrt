---
name: flash-zerowrt
description: |
  Flash ZeroWrt firmware onto an x86_64 device, either by writing an image to a disk/USB stick
  or over the air (OTA) from a running ZeroWrt box.
  Covers image selection (EFI vs legacy BIOS, squashfs vs ext4, combined vs rootfs), checksum
  verification, safe disk writing, the luci-app-ota check/download/apply flow over SSH, and
  post-flash verification (build.json, /usr/bin/ota permissions, package feeds, kmods feed).
  Use when: 刷写 ZeroWrt、烧录固件、写 U 盘、制作启动盘、在线升级/OTA 升级、sysupgrade、
  checking whether a ZeroWrt device can update, or diagnosing "OTA 后台没有响应" / "已是最新版本".
allowed-tools:
  - Bash
  - Read
  - Grep
  - Glob
---

# Flash ZeroWrt

Two paths, pick one:

| Situation | Path |
| --- | --- |
| Device has no working firmware, or you want a clean install | **A. Write an image** (disk / USB) |
| Device already runs ZeroWrt and is reachable | **B. OTA** (no USB needed) |

Artifacts come from <https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64> or the mirror
<https://ota.tatalvpai.vip/>.

## Safety rules (do not skip)

1. **Never write to a disk without confirming the target with the user.** `dd` to the wrong `/dev/sdX`
   destroys data with no undo. Print `lsblk -o NAME,SIZE,MODEL` and get an explicit "yes".
2. **Always verify the checksum** before writing or flashing.
3. Never write to a mounted device, and never to a partition (`/dev/sda1`) — only whole disks (`/dev/sda`).
4. Do not run `firstboot`, `sysupgrade -n`, `cfdisk` or `resize2fs` unless the user asked for them —
   they destroy settings/data.
5. On a live router, prefer `ota apply --keep 1` (keeps settings). Only use `--keep 0` when asked.
6. Firmware flashing always carries risk; say so once, then follow the user's decision.

## A. Write an image (fresh install)

### A1. Pick the right file

| Need | File |
| --- | --- |
| UEFI boot (recommended) | `zerowrt-<ver>-x86-64-generic-squashfs-combined-efi.img.gz` |
| Legacy BIOS / CSM | `zerowrt-<ver>-x86-64-generic-squashfs-combined.img.gz` |
| Writable root, no factory reset | `...-ext4-combined-efi.img.gz` / `...-ext4-combined.img.gz` |
| PVE / ESXi / custom GRUB | `...-squashfs-rootfs.img.gz` + `...-kernel.bin` |

How to tell the boot mode: BIOS setup offers UEFI (and the disk is GPT) → `-efi`; only Legacy/CSM →
plain `combined`. On a running Linux: `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`.

Wrong choice does not damage anything, it just will not boot — re-flash with the other file.

### A2. Verify

```sh
./scripts/verify-image.sh <image> sha256sums.txt
```

### A3. Write

Linux/macOS:

```sh
sudo ./scripts/write-image.sh <image> /dev/sdX --yes
```

Windows: balenaEtcher or Rufus in **DD mode** with the decompressed `.img` (never "ISO mode").

### A4. First boot

- LuCI <http://10.0.0.1/>, SSH `root` / `password` — tell the user to change the password
- Bigger disk? System → DiskMan → select the root partition (*Expand*) → reboot
- LAN address: Network → Interfaces → LAN

## B. OTA (running device)

```sh
./scripts/ota-flash.sh 10.0.0.1 root          # dry run: shows the check result
./scripts/ota-flash.sh 10.0.0.1 root --yes    # actually download + flash + wait for reboot
```

Manual equivalent over SSH:

```sh
ssh root@10.0.0.1 'ota check'      # look at matched_key / newer
ssh root@10.0.0.1 'ota download'
ssh root@10.0.0.1 'ota status'     # poll until state = downloaded
ssh root@10.0.0.1 'ota apply --keep 1'   # returns immediately, device then reboots
```

`ota apply` launches `sysupgrade` in the background and answers in under a second; the SSH session drops
when the box reboots. That is expected — do not treat it as an error, and wait for the device to come back.

## Post-flash verification (always do this)

```sh
ssh root@10.0.0.1 '
  cat /etc/os-release | head -3
  cat /etc/ota/build.json
  ls -l /usr/bin/ota /usr/libexec/ota-download
  ota info | head -c 300; echo
  cat /etc/apk/repositories.d/distfeeds.list
'
```

Checklist:

- [ ] `/etc/ota/build.json` exists and its `build_date` is the new build
- [ ] `/usr/bin/ota` is **executable** (`-rwxr-xr-x`); if it is `-rw-r--r--`, the OTA page will say
      "OTA 后台没有响应" — fix with `chmod 755 /usr/bin/ota` and report it upstream
- [ ] `ota info` returns JSON with `ok: true`
- [ ] `distfeeds.list` contains the kmods line (`https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb`)
      and the plugin feed (`https://opkg.tatalvpai.vip/openwrt-25.12/<arch>/packages.adb`)
- [ ] `apk update` succeeds
- [ ] `grep '^kernel=' /etc/apk/world` matches the kmods directory name

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| Does not boot at all | Wrong boot mode (EFI image on a BIOS box or the reverse) — re-flash the other file |
| OTA page all "—", "OTA 后台没有响应" | `/usr/bin/ota` lost its execute bit → `chmod 755 /usr/bin/ota`; the firmware build must ship it as 755 |
| `ota check` says `newer: false` but a new build exists | Stale index entry or the device key is missing; compare the *Device key* with <https://ota.tatalvpai.vip/ota.json> |
| `no firmware for this device in the index` | Device key not published — wait for the index refresh (few minutes after a build) or set it under OTA → Configuration |
| Download fails / very slow | GitHub is slow: set the accelerator under OTA → Configuration (default `gh-proxy.tatalvpai.vip`) |
| Disk still small after flashing | Expand the overlay with DiskMan or `cfdisk` + `resize2fs` |
| Settings lost | Next time use `--keep 1` / `sysupgrade -k`; backups come from `sysupgrade -b` |

## Reference

- `scripts/verify-image.sh`, `scripts/write-image.sh`, `scripts/ota-flash.sh`
- Repository docs: `docs/ota.md`, `docs/kmods.md`, `docs/troubleshooting.md`
