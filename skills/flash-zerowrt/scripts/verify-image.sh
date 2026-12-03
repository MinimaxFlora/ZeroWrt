#!/bin/sh
# verify-image.sh <image> [sha256sums.txt]
# Checks an image against the sha256sums.txt published with the release.
set -eu

img=${1:-}
sums=${2:-sha256sums.txt}

if [ -z "$img" ] || [ ! -f "$img" ]; then
	echo "usage: $0 <image> [sha256sums.txt]" >&2
	exit 2
fi

if [ ! -f "$sums" ]; then
	echo "error: checksum file not found: $sums" >&2
	echo "download it from the same release as the image" >&2
	exit 2
fi

base=$(basename "$img")
want=$(awk -v f="$base" '$2 == f || $2 == "*" f { print $1; exit }' "$sums")

if [ -z "$want" ]; then
	echo "error: $base is not listed in $sums" >&2
	exit 1
fi

if command -v sha256sum >/dev/null 2>&1; then
	got=$(sha256sum "$img" | awk '{ print $1 }')
elif command -v shasum >/dev/null 2>&1; then
	got=$(shasum -a 256 "$img" | awk '{ print $1 }')
else
	echo "error: neither sha256sum nor shasum is available" >&2
	exit 2
fi

if [ "$want" = "$got" ]; then
	echo "OK  $base"
	exit 0
fi

echo "MISMATCH  $base" >&2
echo "  expected: $want" >&2
echo "  actual  : $got" >&2
echo "the download is corrupt or truncated - download it again" >&2
exit 1
