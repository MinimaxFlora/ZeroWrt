## Download and write the image

> **Purpose**: answer "which file do I download, how do I verify it, how do I write it, why will it not
> boot".

### 02.1 Pick the image

Decide the boot mode first:

| Machine | File |
| --- | --- |
| UEFI (disk is GPT) | `zerowrt-<ver>-x86-64-generic-squashfs-combined-efi.img.gz` |
| Legacy BIOS / CSM | `zerowrt-<ver>-x86-64-generic-squashfs-combined.img.gz` |

How to tell: the firmware setup offers UEFI and the disk is GPT -> UEFI; only Legacy/CSM -> legacy.
On a running Linux: `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`.

Then the filesystem:

| | squashfs | ext4 |
| --- | --- | --- |
| Root filesystem | read-only plus overlay | writable directly |
| Factory reset | yes (`firstboot`) | no, re-flash instead |
| Recommended | **yes** | only when a writable root is needed |

`*-rootfs.img.gz` and `*-kernel.bin` are for PVE / ESXi / custom GRUB setups — do not write them to a
bare machine.

### 02.2 Verify (always)

```sh
sha256sum -c sha256sums.txt
# or just the main image
sha256sum zerowrt-*-combined-efi.img.gz
```

On Windows: `certutil -hashfile <file> SHA256` and compare against `sha256sums.txt`.

### 02.3 Write

Linux / macOS:

```sh
gunzip -c zerowrt-*-combined-efi.img.gz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

Windows: **balenaEtcher** or **Rufus** in **DD mode** with the decompressed `.img` (never ISO mode).

WARNING: `/dev/sdX` is the whole disk, not a partition. Writing the wrong disk destroys data with no
undo — check capacity and model with `lsblk` first.

### 02.4 First boot

1. Boot the machine, open <http://10.0.0.1/>
2. User `root`, password `password` — **change it immediately**
3. Expand the disk if it is larger than the image (`03-first-boot.md`)
4. If it does not boot, see 02.5

### 02.5 It will not boot

| Symptom | Cause | Fix |
| --- | --- | --- |
| Nothing, no boot entry in the firmware setup | wrong boot mode | re-write with the other file (`-efi` vs `combined`) |
| Stuck at a GRUB prompt | written to a partition, or not flushed | write to the whole disk and `sync` |
| Boots but LuCI does not load | browser is going through a proxy | disable the proxy or use a private window for `10.0.0.1` |
| Reboots in a loop | hardware fault or a bad write | verify the checksum again and re-write |

### 02.6 No USB stick?

A running Linux box can write the target disk directly:

```sh
gunzip -c zerowrt-*.img.gz | sudo dd of=/dev/nvme0n1 bs=4M status=progress conv=fsync
```

Or build a VM in PVE with `rootfs.img.gz` plus `kernel.bin` and add `console=ttyS0` to the kernel
command line.
