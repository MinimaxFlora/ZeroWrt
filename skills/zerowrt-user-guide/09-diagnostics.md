## Diagnostics and recovery

> **Purpose**: answer "how do I check the state, back up, factory reset, flash by hand".

### 09.1 One command that collects every fact

```sh
{
  echo "== os-release ==";      grep -E '^(NAME|VERSION)=' /etc/os-release
  echo "== build ==";           cat /etc/ota/build.json
  echo "== ota ==";             ls -l /usr/bin/ota; ota info | head -c 300
  echo "== kernel ==";          grep '^kernel=' /etc/apk/world
  echo "== feeds ==";           cat /etc/apk/repositories.d/distfeeds.list
  echo "== disk ==";            df -h /
  echo "== memory ==";          free -m
  echo "== uptime ==";          uptime
} 2>&1
```

When a user reports a problem, ask for this output first — it saves several rounds of guessing.

### 09.2 Logs

```sh
logread | tail -50              # system log
logread -e ota                  # OTA related
logread -e apk                  # package manager related
dmesg | tail -50                # kernel log
```

LuCI: **Status -> System Log** and **Kernel Log**.

### 09.3 Feed reachability

```sh
curl -sI https://ota.tatalvpai.vip/ota.json | head -3
curl -sI https://opkg.tatalvpai.vip/ | head -3
curl -sI https://kmod.tatalvpai.vip/ | head -3
apk update
```

Three 200s and an `apk update` without a signature error means the feeds are healthy.

### 09.4 Backup and restore

```sh
# back up (includes /etc/config and the sysupgrade keep list)
sysupgrade -b /tmp/backup.tar.gz
# restore
sysupgrade -r /tmp/backup.tar.gz
```

The archive lands in `/tmp`, which is lost on reboot — copy it off the box. LuCI:
**System -> Backup / Flash Firmware**.

### 09.5 Factory reset

WARNING: every setting is lost (the overlay of a squashfs image is wiped).

```sh
firstboot -y && reboot
```

LuCI: **System -> Backup / Flash Firmware -> Perform reset**. ext4 images have no overlay to reset —
re-flash the image instead.

### 09.6 Flashing by hand

**System -> Backup / Flash Firmware -> Flash new firmware image**, or on the box:

```sh
sysupgrade -v /tmp/zerowrt-*.img.gz     # keep settings
sysupgrade -n /tmp/zerowrt-*.img.gz     # wipe settings
```

Compare the `sha256sum` first; the wrong file can leave the box unbootable.

### 09.7 Recovery

| Situation | Action |
| --- | --- |
| LuCI reachable | re-flash with OTA or the flash page |
| SSH works, LuCI broken | `sysupgrade -v <image>` |
| Nothing answers | pull the disk, write the image from another machine, or boot a USB stick and `dd` it back |
| ext4 image with a broken system | only a re-write helps; data is not recoverable |

### 09.8 What to include in a bug report

- version: `grep VERSION= /etc/os-release`
- build time: `cat /etc/ota/build.json`
- symptom: which page, what was clicked, the exact error text
- related log: `logread -e <keyword>`
- the output of 09.1
