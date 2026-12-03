#!/bin/sh
# ota-flash.sh [host] [user] [--yes]
#
# Checks for an update on a running ZeroWrt box, downloads it, flashes it and waits for the
# device to come back. Without --yes it only performs the check (dry run).
set -eu

host=${1:-10.0.0.1}
user=${2:-root}
confirm=${3:-}
target="$user@$host"
ssh_opts="-o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new"

say() { printf '%s\n' "$*"; }

say "== checking $host =="
check=$(ssh $ssh_opts "$target" 'ota check' 2>&1) || { say "$check"; exit 1; }
say "$check"

newer=$(printf '%s' "$check" | sed -n 's/.*"newer": *\(true\|false\).*/\1/p' | head -n 1)
key=$(printf '%s' "$check" | sed -n 's/.*"matched_key": *"\([^"]*\)".*/\1/p' | head -n 1)

[ -n "$key" ] || { say "could not parse the check result"; exit 1; }

if [ "$newer" != "true" ]; then
	say "no newer firmware for device key $key - nothing to do"
	exit 0
fi

if [ "$confirm" != "--yes" ]; then
	say ""
	say "an update is available for $key; re-run with --yes to flash it"
	exit 1
fi

say "== downloading =="
ssh $ssh_opts "$target" 'ota download' || { say "download did not start"; exit 1; }

i=0
while [ "$i" -lt 200 ]; do
	state=$(ssh $ssh_opts "$target" 'ota status' | sed -n 's/.*"state": *"\([a-z_]*\)".*/\1/p' | head -n 1)
	case "$state" in
		downloaded)
			say "download finished"
			break
			;;
		error)
			say "download failed - see 'ota status' on the device"
			exit 1
			;;
		"")
			say "device stopped answering (rebooting?)"
			break
			;;
	esac
	i=$((i + 1))
	sleep 3
done

if [ "$state" != "downloaded" ] && [ -n "$state" ]; then
	say "download did not finish within 10 minutes"
	exit 1
fi

say "== flashing (the device reboots when it is done) =="
ssh $ssh_opts "$target" 'ota apply --keep 1' 2>/dev/null || true

say "waiting for the device to come back..."
i=0
while [ "$i" -lt 90 ]; do
	sleep 5
	if ssh $ssh_opts -o BatchMode=yes "$target" 'echo up' >/dev/null 2>&1; then
		say "device is back"
		say ""
		ssh $ssh_opts "$target" '
			head -3 /etc/os-release
			cat /etc/ota/build.json 2>/dev/null
			ls -l /usr/bin/ota 2>/dev/null
		'
		exit 0
	fi
	i=$((i + 1))
done

say "device did not come back within ~7 minutes - check it locally"
exit 1
