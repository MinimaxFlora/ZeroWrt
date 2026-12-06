#!/bin/sh
# pve-import.sh <image.img> <vmid> [options]
#
# Creates a Proxmox VE VM from a ZeroWrt raw disk image:
#   qm create (q35 + OVMF + EFI disk, Secure Boot off) -> qm importdisk ->
#   attach the imported volume to scsi0 -> boot order -> optional disk resize.
#
# Run on the Proxmox VE host as root. Uses the volume that qm importdisk reports,
# so it never confuses the EFI disk (disk-0) with the imported system disk (disk-1).
set -eu

usage() {
	cat >&2 <<'EOF'
usage: pve-import.sh <image.img> <vmid> [options]

  --storage <id>     storage for the disk (default: local-lvm)
  --name <name>      VM name (default: ZeroWrt)
  --firmware <mode>  uefi (default, needs the -efi image) or bios (combined image)
  --lan <bridge>     LAN bridge, net0 (default: vmbr0)
  --wan <bridge>     optional WAN bridge, net1
  --memory <MB>      default: 1024
  --cores <n>        default: 2
  --disk-size <size> grow the disk after import, e.g. 2G
  --start            start the VM after creation
  --dry-run          print the commands, change nothing

  The image must be decompressed (.img). Upload it to
  /var/lib/vz/template/iso/ or any path readable by root.
EOF
	exit 2
}

die() { echo "error: $*" >&2; exit 1; }
bad() { echo "error: $*" >&2; exit 2; }

[ $# -ge 2 ] || usage
img=$1
vmid=$2
shift 2

storage=local-lvm
name=ZeroWrt
firmware=uefi
lan=vmbr0
wan=
memory=1024
cores=2
disk_size=
do_start=0
dry_run=0

while [ $# -gt 0 ]; do
	case "$1" in
		--storage) storage=${2:-}; shift 2 ;;
		--name) name=${2:-}; shift 2 ;;
		--firmware) firmware=${2:-}; shift 2 ;;
		--lan) lan=${2:-}; shift 2 ;;
		--wan) wan=${2:-}; shift 2 ;;
		--memory) memory=${2:-}; shift 2 ;;
		--cores) cores=${2:-}; shift 2 ;;
		--disk-size) disk_size=${2:-}; shift 2 ;;
		--start) do_start=1; shift ;;
		--dry-run) dry_run=1; shift ;;
		-h|--help) usage ;;
		*) echo "error: unknown option: $1" >&2; usage ;;
	esac
done

if [ -z "$storage" ] || [ -z "$name" ] || [ -z "$lan" ]; then
	usage
fi
case "$firmware" in uefi|bios) ;; *) bad "--firmware must be uefi or bios" ;; esac
case "$vmid" in ''|*[!0-9]*) bad "vmid must be a number, got: $vmid" ;; esac
case "$memory" in ''|*[!0-9]*) bad "--memory must be a number of MB" ;; esac
case "$cores" in ''|*[!0-9]*) bad "--cores must be a number" ;; esac
if [ -n "$disk_size" ]; then
	case "$disk_size" in *[!0-9MGTP]) bad "--disk-size must look like 2G or 2048M" ;; esac
fi
[ "$memory" -ge 256 ] || bad "--memory must be at least 256 MB"
[ "$cores" -ge 1 ] || bad "--cores must be at least 1"

case "$img" in
	*.gz) bad "decompress the image first: gunzip -k $img" ;;
	*.img) ;;
	*) bad "expected a .img file, got: $img" ;;
esac
[ -f "$img" ] || bad "no such image: $img"
bytes=$(wc -c <"$img" | tr -d ' ')
[ "$bytes" -ge 20971520 ] || bad "$bytes bytes is not a firmware image"

if [ "$dry_run" -eq 0 ]; then
	[ "$(id -u)" -eq 0 ] || die "run this on the Proxmox VE host as root"
	command -v qm >/dev/null 2>&1 || die "qm not found; run this on the Proxmox VE host"
	if qm status "$vmid" >/dev/null 2>&1; then
		die "VM $vmid already exists; pick another vmid"
	fi
	pvesm status --storage "$storage" >/dev/null 2>&1 || die "unknown storage: $storage"
	ip link show "$lan" >/dev/null 2>&1 || die "no such bridge: $lan"
	if [ -n "$wan" ]; then
		ip link show "$wan" >/dev/null 2>&1 || die "no such bridge: $wan"
	fi
fi

run() {
	if [ "$dry_run" -eq 1 ]; then
		printf 'DRY-RUN:'
		printf ' %s' "$@"
		printf '\n'
		return 0
	fi
	"$@"
}

echo "image    : $img ($(awk -v b="$bytes" 'BEGIN { printf "%.0f MB", b / 1048576 }'))"
echo "vmid     : $vmid ($name)"
echo "firmware : $firmware"
echo "storage  : $storage"
echo "network  : net0=$lan${wan:+ net1=$wan}"
echo

if [ "$firmware" = uefi ]; then
	run qm create "$vmid" --name "$name" --ostype l26 --machine q35 --bios ovmf \
		--cpu host --cores "$cores" --memory "$memory" --scsihw virtio-scsi-single \
		--efidisk0 "$storage:1,efitype=4m,pre-enrolled-keys=0" \
		--serial0 socket --vga serial0 --net0 "virtio,bridge=$lan"
else
	run qm create "$vmid" --name "$name" --ostype l26 \
		--cpu host --cores "$cores" --memory "$memory" --scsihw virtio-scsi-single \
		--serial0 socket --vga serial0 --net0 "virtio,bridge=$lan"
fi

if [ -n "$wan" ]; then
	run qm set "$vmid" --net1 "virtio,bridge=$wan"
fi

if [ "$dry_run" -eq 1 ]; then
	printf 'DRY-RUN: qm importdisk %s %s %s --format raw\n' "$vmid" "$img" "$storage"
	printf 'DRY-RUN: qm set %s --scsi0 <volume reported by importdisk>\n' "$vmid"
	printf 'DRY-RUN: qm set %s --boot order=scsi0\n' "$vmid"
	[ -n "$disk_size" ] && printf 'DRY-RUN: qm disk resize %s scsi0 %s\n' "$vmid" "$disk_size"
	[ "$do_start" -eq 1 ] && printf 'DRY-RUN: qm start %s\n' "$vmid"
	exit 0
fi

import_out=$(qm importdisk "$vmid" "$img" "$storage" --format raw 2>&1) || {
	printf '%s\n' "$import_out" >&2
	die "qm importdisk failed"
}
printf '%s\n' "$import_out"

vol=$(printf '%s\n' "$import_out" | grep -oE '[A-Za-z0-9_.-]+:vm-[0-9]+-disk-[0-9]+' | tail -n 1)
[ -n "$vol" ] || die "could not read the imported volume from qm output; attach it manually with qm config $vmid"

qm set "$vmid" --scsi0 "$vol"
qm set "$vmid" --boot order=scsi0
if [ -n "$disk_size" ]; then
	qm disk resize "$vmid" scsi0 "$disk_size"
fi

echo
qm config "$vmid"
echo

if [ "$do_start" -eq 1 ]; then
	qm start "$vmid"
	echo "started; console: qm terminal $vmid"
else
	echo "created; start with: qm start $vmid && qm terminal $vmid"
	echo "open the console and check that it boots, then finish the steps in VERIFY.md"
fi
