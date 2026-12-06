---
name: flash-firmware
description: "Install ZeroWrt on x86_64: write a disk or USB image with balenaEtcher or Rufus, dd it from Linux, import it as a Proxmox VE or ESXi virtual disk, or run an OTA update on a running box. Use when the user asks to flash, burn, install, reinstall or upgrade ZeroWrt, make a bootable USB, set up a VM, or diagnose a failed install, boot or OTA."
---

# Flash ZeroWrt

Pick a path before touching anything.

| Situation | Path |
| --- | --- |
| Clean install on bare metal from Windows or macOS | A1: balenaEtcher or Rufus |
| Clean install from a Linux host, or to a second disk | A2: `scripts/write-image.sh` |
| Proxmox VE or ESXi | B: import as a VM disk (`VM.md`) |
| The box runs ZeroWrt and answers on SSH | C: OTA, no USB needed |

Artifacts: <https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64>, mirror <https://ota.tatalvpai.vip/>.

## Non-negotiables

1. **List the target disks and get an explicit confirmation by number and size.** Never write to a disk the user has not named. Writing erases every partition on it; there is no undo.
2. **Verify the checksum before writing.** No checksum, no write.
3. **Whole disks only**: `/dev/sda`, `/dev/nvme0n1`, `\\.\PhysicalDrive1`. Never a partition, never a mounted disk.
4. **Always write in raw/DD mode.** Rufus's ISO Image mode writes a filesystem instead of the disk image and produces a disk that does not boot.
5. **Turn Secure Boot off** for the first boot. The image bootloader is unsigned.
6. OTA keeps settings by default (`--keep 1`). Pass `--keep 0` only when asked.
7. Say "flashing destroys the target disk, keep a backup" once, then follow the user's decision.

## Phase 0 - establish the facts

- Boot mode of the target: UEFI (GPT) or legacy BIOS/CSM. It decides the file, see `IMAGES.md`.
- Target disk: number, size, model, and whether it holds data the user needs.
- Host OS: Windows/macOS (GUI tools) or Linux (scripts).
- For VMs: PVE vmid, storage, bridges; ESXi datastore, firmware mode, controller.

## Phase 1 - verify the artifact

```sh
scripts/verify-image.sh <image> [sha256sums.txt]
```

Exit `0` = safe to proceed, `1` = mismatch, `2` = usage or missing file. On Windows without a shell, compare `Get-FileHash -Algorithm SHA256` with the release `sha256sums.txt`.

## Phase 2 - bare metal

### 2.1 List the candidate disks

```sh
scripts/list-disks.sh          # Linux / macOS
```

```powershell
scripts/list-disks.ps1         # Windows
```

Show the user the list and ask which disk to erase. Confirm the answer back with number, size and model before writing.

### 2.2 Prepare the write source

Windows users flash with **balenaEtcher** (<https://etcher.balena.io/>) or **Rufus** (<https://rufus.ie/>);
macOS users use Etcher. Both accept `.iso`. The firmware is a raw `.img`, so produce a `.iso` copy first:

```sh
scripts/img-to-iso.sh zerowrt-*-combined-efi.img.gz
```

```powershell
scripts/img-to-iso.ps1 -Image .\zerowrt-*-combined-efi.img.gz
```

The bytes are unchanged: both tools write `.iso` sector by sector, so this is a raw copy with an `.iso` name, not an ISO9660 filesystem. Do not convert it with ISO-authoring tools.

### 2.3 Write

**balenaEtcher**

1. *Flash from file* -> select the `.iso`.
2. *Select target* -> the disk confirmed in 2.1. Etcher hides system drives by default; do not re-enable them.
3. *Flash!* -> confirm the warning and the admin prompt.
4. Wait for *Flash Complete*, then close Etcher and remove the medium.

**Rufus**

1. *Device* -> the disk confirmed in 2.1.
2. *SELECT* -> the `.iso`.
3. *START*. If asked for a mode, choose **Write in DD Image mode**, then confirm the data-loss warning.
4. Wait for *READY*.

**Linux**

```sh
sudo scripts/write-image.sh <image> /dev/sdX --dry-run   # prints the plan, writes nothing
sudo scripts/write-image.sh <image> /dev/sdX --yes       # after the user confirms the device
```

### 2.4 Boot

1. Enter the firmware setup, disable Secure Boot, keep the boot mode that matches the image (UEFI for `-efi`, legacy for `combined`).
2. Boot from the medium once (boot menu key: F12, F11, Esc or Del).
3. If the disk stays first in the boot order and the box boots from it, no further setup is needed.

### 2.5 First boot

- LuCI: <http://10.0.0.1/>, user `root`, password `password`. Change it immediately.
- Expand the overlay if the disk is larger than the image (DiskMan -> root partition -> *Expand* -> reboot).
- Then continue with `VERIFY.md`.

## Phase 3 - virtual machines

Both hypervisors boot the same `combined-efi` image directly; command sequences, console setup and
failure modes are in `VM.md`.

**Proxmox VE** (run on the PVE host, image already uploaded to `/var/lib/vz/template/iso/`):

```sh
scripts/pve-import.sh zerowrt-*-combined-efi.img 100 \
  --storage local-lvm --lan vmbr0 --wan vmbr1 --disk-size 2G --start
```

Manual equivalent:

```sh
qm create 100 --name ZeroWrt --ostype l26 --machine q35 --bios ovmf --cpu host \
  --cores 2 --memory 1024 --scsihw virtio-scsi-single \
  --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0 \
  --net0 virtio,bridge=vmbr0 --serial0 socket --vga serial0

qm importdisk 100 /var/lib/vz/template/iso/zerowrt-x86-64-generic-squashfs-combined-efi.img local-lvm
# "unused0: successfully imported disk 'local-lvm:vm-100-disk-1'"
qm set 100 --scsi0 local-lvm:vm-100-disk-1
qm set 100 --boot order=scsi0
qm disk resize 100 scsi0 2G
qm start 100
```

With an EFI disk present, `qm importdisk` creates the system disk as `disk-1`; attach the volume it printed, not `disk-0`. `pre-enrolled-keys=0` is required, otherwise OVMF refuses the unsigned bootloader.

**ESXi**: convert, upload, clone, attach.

```sh
scripts/img-to-vmdk.sh zerowrt-*-combined-efi.img
# upload the .vmdk, then on the ESXi host:
# vmkfstools -i <uploaded>.vmdk ZeroWrt.vmdk -d thin
# vmkfstools -X 2G ZeroWrt.vmdk
```

Create the VM with Linux 64-bit guest OS, **EFI** firmware, no default disk, then *Add hard disk -> Existing hard disk*. Boot order: hard disk first, Secure Boot off.

## Phase 4 - OTA

Dry run by default; it only runs `ota check` and reports.

```sh
scripts/ota-flash.sh 10.0.0.1 root            # check only
scripts/ota-flash.sh 10.0.0.1 root --yes      # download, flash, wait for the box to come back
```

Manual equivalent:

```sh
ssh root@<host> 'ota check'
ssh root@<host> 'ota download'
ssh root@<host> 'ota status'
ssh root@<host> 'ota apply --keep 1'
```

`ota apply` starts `sysupgrade` in the background and answers immediately; the SSH connection drops when the box reboots. A dropped connection here is expected. Wait for the device to answer again.

## Verify (never skip)

Run `VERIFY.md` and report each line. The two that catch real regressions:

- `/usr/bin/ota` must be executable. `-rw-r--r--` makes the OTA page report "OTA backend not responding".
- `grep '^kernel=' /etc/apk/world` must equal the kmods directory name in `distfeeds.list`.

## When something fails

`TROUBLESHOOTING.md`: symptom, cause, fix. It covers wrong boot mode, ISO-mode writes, PVE disk mix-ups, ESXi controller mismatch, Secure Boot, stale OTA index and lost settings.

## Scripts

| Script | Purpose | Safe default |
| --- | --- | --- |
| `scripts/verify-image.sh` | sha256 + gzip integrity | read-only |
| `scripts/write-image.sh` | write an image to a whole disk (Linux) | `--dry-run`; needs `--yes` |
| `scripts/list-disks.sh` | list whole disks (Linux/macOS) | read-only |
| `scripts/list-disks.ps1` | list whole disks (Windows) | read-only |
| `scripts/img-to-iso.sh` | raw `.img` -> `.iso` for Etcher/Rufus | refuses to overwrite |
| `scripts/img-to-iso.ps1` | same, Windows | refuses to overwrite |
| `scripts/img-to-vmdk.sh` | raw `.img` -> `.vmdk` for ESXi | refuses to overwrite |
| `scripts/pve-import.sh` | create and import a PVE VM | `--dry-run` available |
| `scripts/ota-flash.sh` | OTA check/download/apply over SSH | check-only; needs `--yes` |

## Reporting back

Report facts: firmware version, `build_date`, `matched_key`, which file went to which disk or VM, and the `VERIFY.md` results. If a step was skipped, say which and why.
