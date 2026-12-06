#!/bin/sh
# list-disks.sh - list whole disks that can be flashed, never partitions.
# Linux: lsblk. macOS: diskutil. Windows: use list-disks.ps1.
set -eu

if command -v lsblk >/dev/null 2>&1; then
	echo "Disks (TYPE=disk). /dev/* are whole disks; /dev/*1 are partitions and must not be used."
	echo
	lsblk -d -o NAME,SIZE,MODEL,TRAN,TYPE,MOUNTPOINT
	exit 0
fi

if command -v diskutil >/dev/null 2>&1; then
	echo "Disks. Use /dev/rdiskN for writing; /dev/diskNsM are partitions."
	echo
	diskutil list
	exit 0
fi

echo "error: neither lsblk nor diskutil found; use Get-Disk in PowerShell on Windows" >&2
exit 2
