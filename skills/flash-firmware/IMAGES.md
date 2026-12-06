# Choosing the image

Every release publishes several images. The wrong choice never damages anything — the box just will
not boot — but it wastes a flash cycle, so decide first.

## Boot mode

| Machine | File |
| --- | --- |
| UEFI (and the disk is GPT) | `zerowrt-<ver>-x86-64-generic-squashfs-combined-efi.img.gz` |
| Legacy BIOS / CSM only | `zerowrt-<ver>-x86-64-generic-squashfs-combined.img.gz` |

Detect it:

- BIOS setup offers "UEFI"/"Secure Boot" and boots from GPT → UEFI
- BIOS setup only offers "Legacy"/"CSM" → legacy
- Running Linux: `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`

## Filesystem

| | squashfs | ext4 |
| --- | --- | --- |
| Root filesystem | read-only, changes go to an overlay | writable directly |
| Factory reset | yes — `firstboot -y && reboot` | no, re-flash instead |
| Disk expansion | expand the overlay | expand the partition |
| Recommended | **yes** | only if you need a writable root |

## Layout

| File | Use |
| --- | --- |
| `*-combined-efi.img.gz` / `*-combined.img.gz` | bootloader + kernel + rootfs; write with dd/Etcher, or import as a PVE/ESXi disk |
| `*-rootfs.img.gz` | root filesystem only; no bootloader, not bootable by itself |
| `*-kernel.bin` | kernel only, for PXE or manual boot entries |
| `*.manifest` | package list, for auditing |
| `sha256sums.txt` | checksums, **required** by `verify-image.sh` |

## Virtual machines

Use the same combined image as bare metal: `-efi` for a UEFI VM (PVE q35 + OVMF, ESXi EFI),
`combined` for a legacy BIOS VM. `qm importdisk` and `qemu-img convert` need the decompressed `.img`;
there is no separate VM image. See `VM.md`.

## Naming

`zerowrt-<openwrt version>-x86-64-generic-<fs>-<layout>[-efi].img.gz`

The `openwrt-` prefix is stripped and `zerowrt-` added at publish time, so the name in the release
matches the name embedded in the OTA index.
