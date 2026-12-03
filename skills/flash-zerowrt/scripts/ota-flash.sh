#!/bin/sh
# ota-flash.sh [host] [user] [--yes] [--keep 0|1] [--timeout SECONDS]
#
# OTA update of a running ZeroWrt box. Safe by default: without --yes it only reports whether an
# update is available. With --yes it downloads, flashes, waits for the box to come back and prints
# the post-flash facts.
set -eu

host=10.0.0.1
user=root
confirm=0
keep=1
timeout=420

while [ $# -gt 0 ]; do
	case "$1" in
		--yes) confirm=1 ;;
		--keep) shift; keep=${1:-1} ;;
		--timeout) shift; timeout=${1:-420} ;;
		-h|--help)
			cat >&2 <<'EOF'
usage: ota-flash.sh [host] [user] [--yes] [--keep 0|1] [--timeout SECONDS]

  --yes              actually download and flash (default: check only)
  --keep 0|1         keep settings after the upgrade (default 1)
  --timeout SECONDS  how long to wait for the box to come back (default 420)
EOF
			exit 2
			;;
		-*) echo "error: unknown option: $1" >&2; exit 2 ;;
		*)
			if [ "$host" = "10.0.0.1" ]; then host=$1; else user=$1; fi
			;;
	esac
	shift
done

target="$user@$host"
ssh_cmd="ssh -o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new -o BatchMode=yes"

say() { printf '%s\n' "$*"; }
die() { say "error: $*" >&2; exit 1; }

say "== preflight: $host =="
$ssh_cmd "$target" 'echo up' >/dev/null 2>&1 || die "cannot ssh to $target (check the address, user and key)"

pre=$($ssh_cmd "$target" '
	if [ ! -x /usr/bin/ota ]; then echo "NO_OTA"; exit 0; fi
	if [ ! -x /sbin/sysupgrade ]; then echo "NO_SYSUPGRADE"; exit 0; fi
	df -k /var/run | awk "NR==2 {print \"DISK \" \$4}"
	cat /etc/os-release | sed -n "s/^VERSION=//p"
') || die "preflight command failed"

case "$pre" in
	*NO_OTA*) die "/usr/bin/ota is missing or not executable - run: chmod 755 /usr/bin/ota" ;;
	*NO_SYSUPGRADE*) die "/sbin/sysupgrade is missing on the device" ;;
esac

free_kb=$(printf '%s\n' "$pre" | awk '/^DISK /{print $2; exit}')
version=$(printf '%s\n' "$pre" | sed -n 's/^"\(.*\)"$/\1/p' | head -n 1)
say "current firmware: ${version:-unknown}"
[ -n "${free_kb:-}" ] && say "free space in /var/run: $((free_kb / 1024)) MB"

need_kb=350000
if [ -n "${free_kb:-}" ] && [ "$free_kb" -lt "$need_kb" ]; then
	say "warning: less than $((need_kb / 1024)) MB free - the download may fail"
fi

say "== check =="
check=$($ssh_cmd "$target" 'ota check') || die "ota check failed"
say "$check"

newer=$(printf '%s' "$check" | sed -n 's/.*"newer": *\(true\|false\).*/\1/p' | head -n 1)
key=$(printf '%s' "$check" | sed -n 's/.*"matched_key": *"\([^"]*\)".*/\1/p' | head -n 1)
remote=$(printf '%s' "$check" | sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | tail -n 1)

case "$newer" in
	true) ;;
	false) say "no newer firmware for device key ${key:-?} - nothing to do"; exit 0 ;;
	*) die "could not parse the check result; run 'ota check' on the device" ;;
esac

say "update available: ${remote:-?} for device key ${key:-?}"

if [ "$confirm" -ne 1 ]; then
	say ""
	say "dry run - re-run with --yes to download and flash"
	exit 1
fi

say "== download =="
$ssh_cmd "$target" 'ota download' >/dev/null || die "could not start the download"

i=0
while [ "$i" -lt 200 ]; do
	state=$($ssh_cmd "$target" 'ota status' 2>/dev/null | sed -n 's/.*"state": *"\([a-z_]*\)".*/\1/p' | head -n 1)
	case "$state" in
		downloaded) say "download finished"; break ;;
		error) die "download failed - run 'ota status' on the device" ;;
		"") die "device stopped answering before the download finished" ;;
	esac
	i=$((i + 1))
	sleep 3
done
[ "${state:-}" = downloaded ] || die "download did not finish in time"

say "== flashing (keep=$keep); the box reboots when done =="
$ssh_cmd "$target" "ota apply --keep $keep" 2>/dev/null || true

say "waiting for $host to come back (up to $((timeout / 60)) min)..."
start=$(date +%s)
while :; do
	sleep 5
	if $ssh_cmd "$target" 'echo up' >/dev/null 2>&1; then
		break
	fi
	now=$(date +%s)
	if [ $((now - start)) -gt "$timeout" ]; then
		die "device did not come back within ${timeout}s - check it locally"
	fi
done

say "device is back"
say ""
$ssh_cmd "$target" '
	grep -E "^(NAME|VERSION)=" /etc/os-release
	cat /etc/ota/build.json 2>/dev/null
	ls -l /usr/bin/ota 2>/dev/null
	ota info 2>/dev/null | head -c 160; echo
'

say ""
say "now run the VERIFY.md checklist before calling it done"
