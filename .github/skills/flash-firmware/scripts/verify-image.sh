#!/bin/sh
# verify-image.sh <image[.gz]> [sha256sums.txt]
#
# Verifies a ZeroWrt image against the sha256sums.txt published with its release and, for
# compressed images, checks that the gzip stream is intact.
#
# exit 0 = verified, 1 = corrupt/mismatch, 2 = usage or missing input.
set -eu

usage() {
	echo "usage: $0 <image[.gz]> [sha256sums.txt]" >&2
	echo "" >&2
	echo "  without the second argument the script looks for sha256sums.txt" >&2
	echo "  next to the image and in the current directory." >&2
	exit 2
}

[ $# -ge 1 ] || usage

img=$1
sums=${2:-}

if [ ! -f "$img" ]; then
	echo "error: no such file: $img" >&2
	exit 2
fi

base=$(basename "$img")

if [ -z "$sums" ]; then
	for c in "$(dirname "$img")/sha256sums.txt" ./sha256sums.txt; do
		if [ -f "$c" ]; then
			sums=$c
			break
		fi
	done
fi

if [ -z "${sums:-}" ] || [ ! -f "$sums" ]; then
	echo "error: sha256sums.txt not found; pass it as the second argument" >&2
	exit 2
fi

want=$(awk -v f="$base" '$2 == f || $2 == "*" f { print $1; exit }' "$sums")

if [ -z "$want" ]; then
	echo "error: $base is not listed in $sums" >&2
	echo "  the checksum file and the image must come from the same release" >&2
	exit 2
fi

if command -v sha256sum >/dev/null 2>&1; then
	got=$(sha256sum "$img" | awk '{ print $1 }')
elif command -v shasum >/dev/null 2>&1; then
	got=$(shasum -a 256 "$img" | awk '{ print $1 }')
else
	echo "error: neither sha256sum nor shasum is available" >&2
	exit 2
fi

if [ "$want" != "$got" ]; then
	echo "MISMATCH  $base" >&2
	echo "  expected: $want" >&2
	echo "  actual  : $got" >&2
	echo "the download is corrupt or truncated - download it again" >&2
	exit 1
fi

case "$img" in
	*.gz)
		if ! gzip -t "$img" 2>/dev/null; then
			echo "error: gzip integrity check failed for $base" >&2
			exit 1
		fi
		;;
esac

bytes=$(wc -c < "$img" | tr -d ' ')
human=$(awk -v b="$bytes" 'BEGIN {
	if (b >= 1073741824) printf "%.1f GB", b / 1073741824;
	else printf "%.0f MB", b / 1048576;
}')

echo "OK  $base  ($human)  sha256 verified"
