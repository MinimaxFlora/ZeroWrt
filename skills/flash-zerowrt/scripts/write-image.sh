#!/bin/sh
# write-image.sh <image[.gz]> <block-device> --yes
#
# Writes a ZeroWrt image to a whole disk. Deliberately refuses to run without --yes and
# refuses mounted devices, because dd to the wrong disk is unrecoverable.
set -eu

img=${1:-}
dev=${2:-}
shift 2 2>/dev/null || true

if [ -z "$img" ] || [ -z "$dev" ] || [ "${1:-}" != "--yes" ]; then
	cat >&2 <<EOF
usage: sudo $0 <image[.gz]> <block-device> --yes

  <block-device> is the WHOLE disk, e.g. /dev/sda or /dev/nvme0n1 - never a partition.
  Everything on that disk will be destroyed.

List candidates with:
  lsblk -o NAME,SIZE,MODEL,MOUNTPOINT
EOF
	exit 2
fi

[ -f "$img" ] || { echo "error: no such image: $img" >&2; exit 2; }
[ -b "$dev" ] || { echo "error: $dev is not a block device" >&2; exit 2; }

case "$dev" in
	*/sd?|*/hd?|*/vd?|*/xvd?|*/nvme?n?|*/mmcblk?) ;;
	*)
		echo "error: $dev looks like a partition or an unusual device; pass the whole disk" >&2
		exit 2
		;;
esac

if [ "$(id -u)" -ne 0 ]; then
	echo "error: run as root (sudo)" >&2
	exit 2
fi

if command -v lsblk >/dev/null 2>&1; then
	mounted=$(lsblk -no MOUNTPOINT "$dev" 2>/dev/null | grep -v '^$' || true)
	if [ -n "$mounted" ]; then
		echo "error: $dev has mounted partitions, refusing to write:" >&2
		echo "$mounted" >&2
		exit 1
	fi
	echo "target device:"
	lsblk -o NAME,SIZE,MODEL,MOUNTPOINT "$dev" || true
	echo
fi

echo "image : $img"
echo "device: $dev"
echo "This destroys everything on $dev. Ctrl-C within 5 seconds to abort."
sleep 5

if command -v gunzip >/dev/null 2>&1; then
	case "$img" in
		*.gz) gunzip -c "$img" | dd of="$dev" bs=4M status=progress conv=fsync ;;
		*)    dd if="$img" of="$dev" bs=4M status=progress conv=fsync ;;
	esac
else
	# busybox dd has no status=progress
	case "$img" in
		*.gz) gunzip -c "$img" | dd of="$dev" bs=4M conv=fsync ;;
		*)    dd if="$img" of="$dev" bs=4M conv=fsync ;;
	esac
fi

sync
echo
echo "done - remove the medium and boot the device (LuCI at http://10.0.0.1/, root/password)"
