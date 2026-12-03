## Online update (OTA)

> **Purpose**: answer "is there a new version, how do I update, why did the update fail". This is the
> most used feature of the firmware.

### 05.1 How it works

```
device /etc/ota/build.json          OTA index https://ota.tatalvpai.vip/ota.json
  device  = x86_64       ──┐
  build_date = 1796277443 ──┤  match candidate keys, take the newest build_date
                            └─►  compare build_date -> is an update needed?
                                        │
                                   download image -> verify SHA256 -> sysupgrade -T pre-check
                                        │
                                   flash keeping settings -> automatic reboot
```

The device key is `device` plus the boot variant: `x86_64+efi` or `x86_64+bios`. If the index has
neither, the page reports "no firmware for this device in the index".

### 05.2 Web UI

**System -> OTA Firmware Update**

1. Press *Check* — the remote version, build time and size are shown
2. When an update exists, press *Download*
3. After the download press *Start installation*; settings are kept by default
4. The device reboots and the page reconnects by itself

### 05.3 Command line

```sh
ota info              # local version, build time, device key, last check result
ota check             # fetch the index and compare; watch matched_key and newer
ota download          # download in the background
ota status            # JSON progress: state / received / total
ota apply --keep 1    # install keeping settings (--keep 0 wipes them)
ota cancel            # cancel the download
```

`ota apply` returns in about a second; the flash runs in the background and the SSH session drops when
the box reboots. **That drop is expected, not a failure.**

### 05.4 Index URL and accelerator

Default index `https://ota.tatalvpai.vip/ota.json`, default download accelerator
`https://gh-proxy.tatalvpai.vip`. Changing them:

```sh
uci set ota.@ota[0].api_url='https://ota.tatalvpai.vip/ota.json'
uci set ota.@ota[0].download_proxy='https://gh-proxy.tatalvpai.vip'
uci commit ota
```

You can also pin the device key manually when the index lacks an entry:

```sh
uci set ota.@ota[0].device='x86_64'
uci commit ota
```

### 05.5 Error table

| Symptom | Cause | Fix |
| --- | --- | --- |
| Every field shows an em dash and the page says "OTA backend not responding" | `/usr/bin/ota` is not executable (older images shipped it 0644) | `chmod 755 /usr/bin/ota`, then check `ota info`; report it as a firmware build bug |
| "no firmware for this device in the index" | the device key is not published | compare the *Device key* on the page with <https://ota.tatalvpai.vip/ota.json>; wait for the index refresh or set `device` manually |
| `newer: false` although a new build exists | a stale entry matched, or the index has not refreshed yet | the index lags a few minutes behind a build; check again, see `09-diagnostics.md` |
| Download stalls or is very slow | GitHub routing | change `download_proxy`, or download the image from the mirror and flash manually |
| Pressing *Start installation* errors but the box does upgrade | the older plugin blocked the call while sysupgrade ran | wait for the reboot; newer builds detach properly |
| Settings are gone after the update | it was flashed with `--keep 0` / `sysupgrade -n` | restore a backup or reconfigure; use `--keep 1` next time |
| Packages cannot be installed after the update | feeds were not refreshed | `apk update`, see `06-packages.md` |

### 05.6 Before you update

1. Back up the config: **System -> Backup / Flash Firmware -> Generate archive**, or
   `sysupgrade -b /tmp/backup.tar.gz`
2. Make sure there is enough free space (the image is roughly 260 MB, more once extracted)
3. Update when idle, and never cut power during the flash
