# Post-flash verification

Run this after **every** flash, A or B. Report each line; do not summarise as "looks fine".

```sh
ssh root@<host> '
  echo "== os-release =="
  grep -E "^(NAME|VERSION)=" /etc/os-release
  echo "== build info =="
  cat /etc/ota/build.json
  echo "== ota binaries =="
  ls -l /usr/bin/ota /usr/libexec/ota-download
  echo "== ota info =="
  ota info | head -c 200; echo
  echo "== feeds =="
  cat /etc/apk/repositories.d/distfeeds.list
  echo "== kernel =="
  grep "^kernel=" /etc/apk/world
'
```

## Checklist

| # | Check | Expected |
| --- | --- | --- |
| 1 | `/etc/os-release` | `NAME="ZeroWrt"` and the expected `VERSION` |
| 2 | `/etc/ota/build.json` | exists, `build_date` matches the release you flashed |
| 3 | `/usr/bin/ota` | `-rwxr-xr-x` — if it is `-rw-r--r--` the OTA page shows "OTA backend not responding" |
| 4 | `/usr/libexec/ota-download` | `-rwxr-xr-x` |
| 5 | `ota info` | JSON with `"ok": true` and a sane `build_date_source` |
| 6 | `distfeeds.list` | contains `https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb` and `https://opkg.tatalvpai.vip/openwrt-25.12/x86_64/packages.adb` |
| 7 | `grep '^kernel='` | exactly equals the `<kernel>` directory in the kmods URL above |
| 8 | `apk update` | completes without a signature error |
| 9 | `df -h /` | overlay is the expected size (expand with DiskMan if not) |
| 10 | LuCI <http://10.0.0.1/> | login page loads, password changed from the default |

## Fixing check 3

If `/usr/bin/ota` is not executable (older images shipped it as `0644`):

```sh
chmod 755 /usr/bin/ota
ota info | head -c 200
```

Then report it — the firmware build must ship that file as `100755` in the repository.

## Optional smoke test

```sh
ssh root@<host> 'ota check' | head -c 400      # matched_key + newer
ssh root@<host> 'apk update && apk search kmod-tcp-bbr | head'
```

A `newer: false` right after flashing is normal — the device is already on the newest build.
