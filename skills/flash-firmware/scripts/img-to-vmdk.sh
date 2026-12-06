#!/bin/sh
# img-to-vmdk.sh <image.img> [--out <file.vmdk>] [--force]
#
# Converts a decompressed ZeroWrt raw image to a VMDK that ESXi can attach.
# Requires qemu-img (qemu-utils on Debian/Ubuntu, brew install qemu on macOS).
set -eu

usage() {
	cat >&2 <<'EOF'
usage: img-to-vmdk.sh <image.img> [--out <file.vmdk>] [--force]

  --out <file.vmdk>  output path (default: same name with .vmdk)
  --force            overwrite an existing output file

Next steps on the ESXi side are in ../VM.md.
EOF
	exit 2
}

[ $# -ge 1 ] || usage
img=$1
shift
out=
force=0
while [ $# -gt 0 ]; do
	case "$1" in
		--out) out=${2:-}; [ -n "$out" ] || usage; shift 2 ;;
		--force) force=1; shift ;;
		-h|--help) usage ;;
		*) echo "error: unknown option: $1" >&2; usage ;;
	esac
done

case "$img" in
	*.gz) echo "error: decompress first: gunzip -k $img" >&2; exit 2 ;;
	*.img) ;;
	*) echo "error: expected a .img file, got: $img" >&2; exit 2 ;;
esac
[ -f "$img" ] || { echo "error: no such image: $img" >&2; exit 2; }
command -v qemu-img >/dev/null 2>&1 || {
	echo "error: qemu-img not found; install qemu-utils (Linux) or qemu (macOS)" >&2
	exit 2
}

[ -n "$out" ] || out=${img%.img}.vmdk
if [ -e "$out" ] && [ "$force" -ne 1 ]; then
	echo "error: $out already exists; pass --force to overwrite" >&2
	exit 2
fi

qemu-img convert -f raw -O vmdk "$img" "$out"

bytes=$(wc -c <"$out" | tr -d ' ')
cat <<EOF

vmdk    : $out ($(awk -v b="$bytes" 'BEGIN { printf "%.0f MB", b / 1048576 }'))
source  : $img

Upload it to a datastore, then attach it as an existing hard disk. See ../VM.md.
EOF
