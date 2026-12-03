#!/bin/sh
# write-image.sh <image[.gz]> <whole-disk> [--dry-run|--yes] [--no-verify]
#
# Writes a ZeroWrt image to a whole disk. Safe by default:
#   * refuses partitions, mounted disks and non-block devices
#   * verifies the checksum first when sha256sums.txt is available
#   * --dry-run prints everything and exits without writing
#   * without --yes it asks for a typed YES
set -eu

usage() {
	cat >&2 <<'EOF'
usage: sudo write-image.sh <image[.gz]> <whole-disk> [--dry-run|--yes] [--no-verify]

  <whole-disk>   /dev/sda, /dev/nvme0n1, ... - never a partition such as /dev/sda1
  --dry-run      print the plan and exit without touching the disk
  --yes          skip the interactive confirmation (still checks everything else)
  --no-verify    skip the checksum step (discouraged)

  list candidates with: lsblk -o NAME,SIZE,MODEL,MOUNTPOINT
EOF
	exit 2
}

[ $# -ge 2 ] || usage

img=$1
dev=$2
shift 2

mode=confirm
verify=1
for arg in "$@"; do
	case "$arg" in
		--dry-run) mode=dry ;;
		--yes) mode=yes ;;
		--no-verify) verify=0 ;;
		-h|--help) usage ;;
		*) echo "error: unknown option: $arg" >&2; usage ;;
	esac
done

[ -f "$img" ] || { echo "error: no such image: $img" >&2; exit 2; }
[ -e "$dev" ] || { echo "error: no such device: $dev" >&2; exit 2; }
[ -b "$dev" ] || { echo "error: $dev is not a block device" >&2; exit 2; }

case "$dev" in
	*/sd[a-z]|*/hd[a-z]|*/vd[a-z]|*/xvd[a-z]|*/nvme[0-9]n[0-9]|*/mmcblk[0-9]|*/loop[0-9]*) ;;
	*)
		echo "error: $dev looks like a partition or an unusual device; pass the whole disk" >&2
		echo "       e.g. /dev/sda (not /dev/sda1), /dev/nvme0n1 (not /dev/nvme0n1p1)" >&2
		exit 2
		;;
esac

bytes=$(wc -c < "$img" | tr -d ' ')
if [ "$bytes" -lt 20971520 ]; then
	echo "error: $img is only $bytes bytes - that is not a firmware image" >&2
	exit 2
fi

if command -v lsblk >/dev/null 2>&1; then
	mounted=$(lsblk -no MOUNTPOINT "$dev" 2>/dev/null | grep -v '^[[:space:]]*$' || true)
	if [ -n "$mounted" ]; then
		echo "error: $dev has mounted partitions, refusing to write:" >&2
		echo "$mounted" >&2
		exit 1
	fi
fi

if [ "$verify" -eq 1 ]; then
	script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
	if [ -x "$script_dir/verify-image.sh" ]; then
		if ! "$script_dir/verify-image.sh" "$img"; then
			echo "" >&2
			echo "checksum verification failed - not writing" >&2
			exit 1
		fi
	else
		echo "warning: verify-image.sh not found next to this script, skipping checksum" >&2
	fi
fi

cat <<EOF

image : $img
device: $dev

EOF

if command -v lsblk >/dev/null 2>&1; then
	lsblk -o NAME,SIZE,MODEL,MOUNTPOINT "$dev" || true
	echo
fi

if [ "$mode" = dry ]; then
	echo "dry run - nothing was written"
	exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
	echo "error: writing a disk requires root (sudo)" >&2
	exit 2
fi

if [ "$mode" != yes ]; then
	echo "Everything on $dev will be destroyed. Type YES to continue:"
	printf '> '
	read -r answer
	[ "$answer" = "YES" ] || { echo "aborted"; exit 1; }
fi

if dd --help 2>&1 | grep -q 'status='; then
	progress='status=progress'
else
	progress=''
fi

case "$img" in
	*.gz) gunzip -c "$img" | dd of="$dev" bs=4M conv=fsync $progress ;;
	*)    dd if="$img" of="$dev" bs=4M conv=fsync $progress ;;
esac

sync
echo
echo "done - remove the medium, boot the device (LuCI http://10.0.0.1/, root/password)"
