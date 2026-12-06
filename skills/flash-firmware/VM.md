# ZeroWrt as a virtual machine

Both hypervisors boot the same release image that a bare-metal install uses: Proxmox VE 8.x/9.x with
q35 + OVMF, and ESXi 7.x/8.x with EFI firmware. There is no separate VM build.

Decide the firmware first:

| VM firmware | Image |
| --- | --- |
| UEFI (OVMF on PVE, EFI on ESXi) | `zerowrt-<ver>-x86-64-generic-squashfs-combined-efi.img.gz` |
| Legacy BIOS (SeaBIOS on PVE, BIOS on ESXi) | `zerowrt-<ver>-x86-64-generic-squashfs-combined.img.gz` |

Verify the download with `scripts/verify-image.sh` and decompress it (`gunzip -k`) before importing.
`*.img.gz` cannot be imported and `*-rootfs.img.gz` has no bootloader.

## Proxmox VE

### Prepare the host

Run everything as root on the PVE node. Check the three inputs first:

```sh
pvesm status                                  # storage names, e.g. local-lvm
ip -br link show type bridge                  # bridges, e.g. vmbr0, vmbr1
qm list                                       # vmid allocation
```

Copy the image to the ISO storage and decompress it:

```sh
scp zerowrt-*-combined-efi.img.gz root@<pve>:/var/lib/vz/template/iso/
gunzip -k /var/lib/vz/template/iso/zerowrt-*-combined-efi.img.gz
```

### Create the VM

Script:

```sh
scripts/pve-import.sh /var/lib/vz/template/iso/zerowrt-*-combined-efi.img 100 \
  --storage local-lvm --lan vmbr0 --wan vmbr1 --disk-size 2G --start
```

Manual, the same steps:

```sh
qm create 100 --name ZeroWrt --ostype l26 --machine q35 --bios ovmf --cpu host \
  --cores 2 --memory 1024 --scsihw virtio-scsi-single \
  --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0 \
  --net0 virtio,bridge=vmbr0 --serial0 socket --vga serial0

qm importdisk 100 /var/lib/vz/template/iso/zerowrt-x86-64-generic-squashfs-combined-efi.img local-lvm
```

`qm importdisk` prints the volume it created:

```
unused0: successfully imported disk 'local-lvm:vm-100-disk-1'
```

Attach that volume, set the boot order and grow the disk:

```sh
qm set 100 --scsi0 local-lvm:vm-100-disk-1
qm set 100 --boot order=scsi0
qm disk resize 100 scsi0 2G
qm start 100
qm config 100
```

Four details decide whether it boots:

- `--machine q35 --bios ovmf` is required for the EFI image; SeaBIOS cannot run it.
- `pre-enrolled-keys=0` leaves Secure Boot off. With keys enrolled, OVMF stops at `BdsDxe: No bootable option or device was found`.
- The EFI disk and the imported disk are separate volumes. With an EFI disk present the import lands on `disk-1` and the EFI disk is `disk-0`; attaching `disk-0` to `scsi0` boots the wrong disk. Use the volume printed by `qm importdisk`.
- `--serial0 socket --vga serial0` sends the console to the serial port, which gives a copy-and-paste terminal; the VM also has a normal VGA console in noVNC.

BIOS VMs: use the `combined.img.gz` image, drop `--machine q35 --bios ovmf --efidisk0`, and keep the
rest. If a legacy VM will not boot from virtio-scsi, attach the disk as SATA instead:

```sh
qm set 100 --delete scsi0
qm set 100 --sata0 local-lvm:vm-100-disk-1
qm set 100 --boot order=sata0
```

### Console and first boot

```sh
qm terminal 100        # serial console, Ctrl+O to leave
```

Press Enter at `Please press Enter to activate this console`. If the serial console stays empty, open
the VM in the web UI and use the noVNC console.

The VM answers on <http://10.0.0.1/> once the LAN interface is up. Log in as `root` / `password`,
change the password, then run `VERIFY.md`.

### Network layout

A router needs two interfaces:

| PVE NIC | Bridge | Inside ZeroWrt | Role |
| --- | --- | --- | --- |
| `net0` | LAN bridge, e.g. `vmbr1` | `eth0` | LAN, DHCP server, 10.0.0.1 |
| `net1` | uplink bridge, e.g. `vmbr0` | `eth1` | WAN, DHCP client |

With one NIC the VM routes nothing: it only serves its own LAN segment. Add the second NIC with
`qm set 100 --net1 virtio,bridge=vmbr0`. Match the bridge order to the roles, not the other way round.

### Grow the disk

`qm disk resize` only grows the virtual disk. Inside ZeroWrt, expand the partition and filesystem as
described in `zerowrt-user-guide/03-first-boot.md`, or with DiskMan in LuCI.

### Snapshots

Take a snapshot before the first package upgrade, and keep the configuration backup outside the VM as
well:

```sh
qm snapshot 100 pre-upgrade
ssh root@10.0.0.1 'sysupgrade -b /tmp/zero-backup.tar.gz'
```

## VMware ESXi

### Convert the image

ESXi cannot attach a raw `.img`, and the datastore uploader expects a VMDK:

```sh
scripts/img-to-vmdk.sh zerowrt-*-combined-efi.img
```

Equivalent:

```sh
qemu-img convert -f raw -O vmdk zerowrt-*-combined-efi.img zerowrt.vmdk
```

`qemu-img` comes from `qemu-utils` on Debian/Ubuntu, `brew install qemu` on macOS, or the QEMU
installer on Windows.

### Upload and prepare on the datastore

1. Datastore browser -> create a folder for the VM, e.g. `ZeroWrt`.
2. Upload `zerowrt.vmdk`.
3. On the ESXi host over SSH, clone it so it can be grown:

```sh
cd /vmfs/volumes/datastore1/ZeroWrt
vmkfstools -i zerowrt.vmdk ZeroWrt.vmdk -d thin
vmkfstools -X 2G ZeroWrt.vmdk
```

Cloning is required because an uploaded VMDK cannot be resized in place, and the image root partition
is about 100 MB.

### Create the VM

1. *Create / Register VM* -> *Create a new virtual machine*.
2. Guest OS family `Linux`, version `Other Linux (64-bit)` (or `Other 6.x Linux (64-bit)`).
3. Storage: the datastore that holds the VMDK.
4. CPU 2, memory 1024 MB, network: the LAN port group; add a second adapter on the uplink port group.
5. Remove the default hard disk and the CD/DVD drive.
6. *VM Options* -> *Boot Options* -> Firmware `EFI`, **uncheck** *Secure Boot*.
7. *Add hard disk* -> *Existing hard disk* -> select `ZeroWrt.vmdk`.
8. Boot order: hard disk first. Controller: the default LSI Logic SAS; if the disk is not detected on
   boot, add a SATA controller and attach the VMDK there instead.

### Console and first boot

Power on and open the web console. The first boot reaches <http://10.0.0.1/> from the LAN port group;
set the root password before connecting it to a production network.

### Grow the disk

Run `vmkfstools -X 2G` before the disk is attached (repeat the clone first if it is already attached),
then expand the partition inside ZeroWrt.

## Failure modes

| Symptom | Cause | Fix |
| --- | --- | --- |
| `BdsDxe: No bootable option or device was found` | Secure Boot keys enrolled in the EFI disk | recreate the EFI disk with `pre-enrolled-keys=0` |
| PVE boots to an EFI shell or blank disk | the EFI disk (`disk-0`) was attached instead of the imported disk | check `qm config`, attach the volume `qm importdisk` printed |
| PVE: no boot device after switching to SATA | boot order still points at `scsi0` | `qm set <vmid> --boot order=sata0` |
| ESXi: "No bootable device" | firmware is BIOS while the image is `-efi`, or Secure Boot is on | set Firmware `EFI`, uncheck Secure Boot, use the matching image |
| ESXi: the imported disk is not detected | storage controller the image has no driver for | attach the VMDK to a SATA controller |
| Console shows nothing | serial console selected but the guest prints to VGA, or the reverse | switch between `qm terminal` and noVNC; on ESXi use the web console |
| The VM answers but has no internet | only one NIC, or WAN attached to the LAN bridge | add `net1` on the uplink bridge and check `ip route` inside the guest |

## Related

- Image choice and naming: `IMAGES.md`
- Post-install checks: `VERIFY.md`
- Failed OTA and package problems: `TROUBLESHOOTING.md`
