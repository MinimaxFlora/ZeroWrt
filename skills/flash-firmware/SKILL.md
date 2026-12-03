---
name: flash-firmware
description: "Flash ZeroWrt firmware onto an x86_64 device: write a disk/USB image, or run an OTA update from a running box. Use when the user asks to flash, burn, install or reinstall ZeroWrt, make a bootable USB, run an online update, or diagnose a failed OTA. Covers burning a USB/disk image, OTA updates and failed-OTA diagnosis."
---

# Flash ZeroWrt

Two paths. Pick one before touching anything.

| Situation | Path |
| --- | --- |
| No working firmware, or a clean install is wanted | **A. Write an image** to disk / USB |
| The box already runs ZeroWrt and answers on SSH | **B. OTA** — no USB needed |

Artifacts: <https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64> or the mirror
<https://ota.tatalvpai.vip/>.

## Non-negotiables

These are gates, not advice. If a gate cannot be satisfied, stop and ask.

1. **Never write to a disk the user has not confirmed by name and size.** Show
   `lsblk -o NAME,SIZE,MODEL,MOUNTPOINT` and get an explicit yes. `dd` to the wrong disk has no undo.
2. **Verify the checksum before writing or flashing.** No checksum, no write.
3. Write **whole disks** only (`/dev/sda`, `/dev/nvme0n1`); never a partition, never a mounted device.
4. Never run `firstboot`, `sysupgrade -n`, `cfdisk`, `resize2fs`, `mkfs` unless the user asked for it.
5. OTA keeps settings by default (`--keep 1`). Only pass `--keep 0` on request.
6. Say "flashing carries risk, keep a backup" **once**, then follow the user's decision.

## Phase 0 — Establish the facts

Ask for, or discover, only what the chosen path needs:

- Path A: target disk (`lsblk`), boot mode of the machine (UEFI vs legacy), disk size
- Path B: host/IP, SSH user, and the output of:

```sh
ssh root@<host> 'ota info; grep -E "^(NAME|VERSION)=" /etc/os-release; ls -l /usr/bin/ota'
```

Read `IMAGES.md` before picking a file.

## Phase 1 — Verify the artifact

```sh
scripts/verify-image.sh <image> [sha256sums.txt]
```

It checks the sha256 against `sha256sums.txt`, and for `.gz` images also tests the gzip integrity.
Exit `0` = safe to proceed, `1` = mismatch, `2` = usage/missing file.

## Phase 2 — Write (path A)

Dry run first — it prints the device, refuses partitions and mounted disks, and never writes:

```sh
sudo scripts/write-image.sh <image> /dev/sdX --dry-run
```

Then, after the user confirms the device:

```sh
sudo scripts/write-image.sh <image> /dev/sdX --yes
```

Without `--yes` the script asks for a typed `YES`, so an accidental run cannot destroy a disk.
Windows: balenaEtcher or Rufus in **DD mode** with the decompressed `.img` — never ISO mode.

## Phase 3 — OTA (path B)

Dry run is the default: it only runs `ota check` and reports.

```sh
scripts/ota-flash.sh 10.0.0.1 root                 # check only
scripts/ota-flash.sh 10.0.0.1 root --yes           # download, flash, wait for the box to come back
```

Manual equivalent:

```sh
ssh root@<host> 'ota check'      # look at matched_key and newer
ssh root@<host> 'ota download'
ssh root@<host> 'ota status'     # poll until state == downloaded
ssh root@<host> 'ota apply --keep 1'
```

`ota apply` starts `sysupgrade` in the background and answers in under a second; SSH then drops when the
box reboots. **A dropped connection here is expected** — it is not a failure. Wait for the device to
answer again before concluding anything.

## Phase 4 — Verify (never skip)

Run the checklist in `VERIFY.md` and report each line. The two that catch real regressions:

- `/usr/bin/ota` must be executable. `-rw-r--r--` makes the OTA page report "OTA backend not responding".
- `grep '^kernel=' /etc/apk/world` must equal the kmods directory name in `distfeeds.list`.

## When something fails

`TROUBLESHOOTING.md` — symptom → cause → fix, including wrong boot mode, stale OTA index, missing
device key, slow GitHub downloads and lost settings.

## Scripts

| Script | Purpose | Safe default |
| --- | --- | --- |
| `scripts/verify-image.sh` | sha256 + gzip integrity | read-only |
| `scripts/write-image.sh` | write image to a whole disk | `--dry-run`; needs `--yes` to write |
| `scripts/ota-flash.sh` | OTA check / download / apply over SSH | check-only; needs `--yes` to flash |

## Reporting back

End with the facts, not adjectives: firmware version, `build_date`, `matched_key`, which file was
written to which device, and the VERIFY.md results. If anything was skipped, say which step and why.
