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

`*-rootfs.img.gz` and `*-kernel.bin` are not bootable on their own. Virtual machines (PVE, ESXi) import
the combined image directly as a disk, see 02.6.

### 02.2 Verify (always)

```sh
sha256sum -c sha256sums.txt
# or just the main image
sha256sum zerowrt-*-combined-efi.img.gz
```

On Windows: `certutil -hashfile <file> SHA256` and compare against `sha256sums.txt`.

### 02.3 Write

Linux:

```sh
gunzip -c zerowrt-*-combined-efi.img.gz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

Windows: **balenaEtcher** (<https://etcher.balena.io/>) or **Rufus** (<https://rufus.ie/>).
macOS: **balenaEtcher**.

1. Decompress the `.img.gz` and, if the tool insists on `.iso`, write a raw `.iso` copy
   (`scripts/img-to-iso.sh` / `scripts/img-to-iso.ps1`); the bytes are unchanged.
2. Etcher: *Flash from file* -> target disk -> *Flash!*.
   Rufus: *Device* -> *SELECT* -> when asked, **Write in DD Image mode** -> *START*.
3. Everything on the target disk is erased. Confirm the disk by size and model first.

Never let the tool use ISO Image mode: it writes a filesystem instead of the disk image and will not
boot.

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

### 02.6 No USB stick, or a virtual machine

A running Linux box can write the target disk directly:

```sh
gunzip -c zerowrt-*.img.gz | sudo dd of=/dev/nvme0n1 bs=4M status=progress conv=fsync
```

PVE / ESXi: import the decompressed combined image as the VM disk, not `rootfs.img.gz`:

```sh
qm create 100 --name ZeroWrt --ostype l26 --machine q35 --bios ovmf --cpu host \
  --cores 2 --memory 1024 --scsihw virtio-scsi-single \
  --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0 \
  --net0 virtio,bridge=vmbr0 --serial0 socket --vga serial0
qm importdisk 100 /var/lib/vz/template/iso/zerowrt-x86-64-generic-squashfs-combined-efi.img local-lvm
qm set 100 --scsi0 local-lvm:vm-100-disk-1
qm set 100 --boot order=scsi0
qm start 100
```

Attach the volume `qm importdisk` prints (with an EFI disk, `disk-1`), keep Secure Boot off, and use EFI
firmware for the `-efi` image. ESXi needs the image converted to VMDK first (`qemu-img convert -f raw
-O vmdk`), then *Add hard disk -> Existing hard disk*. Full sequences and failure modes:
`../flash-firmware/VM.md`.
