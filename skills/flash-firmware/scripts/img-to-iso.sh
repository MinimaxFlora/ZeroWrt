#!/bin/sh
# img-to-iso.sh <image.img[.gz]> [--out <file.iso>] [--force]
#
# Copies a ZeroWrt raw disk image to a .iso file for balenaEtcher / Rufus.
# The bytes are unchanged: these tools write .iso sector by sector, exactly like .img.
# Run this only when a tool insists on .iso; writing the .img directly is equivalent.
set -eu

usage() {
	cat >&2 <<'EOF'
usage: img-to-iso.sh <image.img[.gz]> [--out <file.iso>] [--force]

  --out <file.iso>  output path (default: same name with .iso)
  --force           overwrite an existing output file

The result is a raw disk image with an .iso name. Write it in DD/raw mode:
  balenaEtcher: Flash from file -> select the .iso -> select the target disk -> Flash
  Rufus: Device -> select the .iso -> "Write in DD Image mode" when asked -> START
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

[ -f "$img" ] || { echo "error: no such image: $img" >&2; exit 2; }

case "$img" in
	*.img.gz) base=${img%.gz} ;;
	*.img) base=$img ;;
	*) echo "error: expected a .img or .img.gz file, got: $img" >&2; exit 2 ;;
esac

[ -n "$out" ] || out=${base%.img}.iso

if [ -e "$out" ] && [ "$force" -ne 1 ]; then
	echo "error: $out already exists; pass --force to overwrite" >&2
	exit 2
fi

tmp=$out.part.$$
trap 'rm -f "$tmp"' EXIT INT TERM

case "$img" in
	*.gz) gunzip -c "$img" >"$tmp" ;;
	*) cp "$img" "$tmp" ;;
esac

bytes=$(wc -c <"$tmp" | tr -d ' ')
if [ "$bytes" -lt 20971520 ]; then
	echo "error: $bytes bytes is not a firmware image" >&2
	exit 1
fi

if [ "${img%.gz}" = "$img" ]; then
	cmp -s "$img" "$tmp" || { echo "error: copy of $img is not identical" >&2; exit 1; }
fi

mv "$tmp" "$out"
trap - EXIT INT TERM

if command -v sha256sum >/dev/null 2>&1; then
	sum=$(sha256sum "$out" | awk '{ print $1 }')
else
	sum=$(shasum -a 256 "$out" | awk '{ print $1 }')
fi

human=$(awk -v b="$bytes" 'BEGIN { if (b >= 1073741824) printf "%.1f GB", b / 1073741824; else printf "%.0f MB", b / 1048576 }')

cat <<EOF

iso     : $out  ($human)
sha256  : $sum
source  : $img

This is a raw disk image with an .iso name, not an ISO9660 filesystem.
Select the target disk in Etcher/Rufus and write in DD/raw mode.
Everything on that disk will be erased.
EOF
