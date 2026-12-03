## Architecture at a glance

> **Purpose**: answer "what is this firmware, what is it made of, where do things live". Once this
> picture is clear, every other question is easier to place.

```
┌──────────────────────────────────────────────────────────────┐
│  LuCI (nginx + ucode)          http://10.0.0.1/              │
│   ├── System -> OTA Firmware Update   <- luci-app-ota        │
│   ├── System -> Software / DiskMan / Backup                  │
│   └── Network / Services / Status                            │
└───────────────┬──────────────────────────────────────────────┘
                │ uci / apk / ubus
┌───────────────▼──────────────────────────────────────────────┐
│  /etc/config/*             UCI settings (everything the UI saves)│
│  /etc/apk/repositories.d/distfeeds.list   package feeds      │
│  /etc/apk/keys/public-key.pem             trusted public key │
│  /etc/ota/build.json                      build identity, used by OTA│
│  /overlay                                 writable layer (squashfs)│
└───────────────┬──────────────────────────────────────────────┘
                │
    ┌───────────┴────────────┬──────────────────────┐
    ▼                        ▼                      ▼
 official feeds          plugin feed            kmods feed
 (base/luci/... on a      opkg.tatalvpai.vip     kmod.tatalvpai.vip
  mirror)                 openwrt-25.12/<arch>   25.12/targets/x86/64
                                                 /<kernel>~<vermagic>-r1
```

## Key paths

| Path | Purpose |
| --- | --- |
| `/etc/config/network` | interfaces, IP, DHCP |
| `/etc/config/firewall` | firewall, port forwards |
| `/etc/config/ota` | OTA index URL, download accelerator, keep settings |
| `/etc/ota/build.json` | this build's identity: `version`, `device`, `build_date` |
| `/etc/apk/repositories.d/distfeeds.list` | every package feed, one `packages.adb` per line |
| `/etc/apk/keys/` | trusted public keys, including the one for the self-hosted feeds |
| `/etc/apk/world` | installed package list; the `kernel=` line is the kernel version |
| `/overlay` | writable layer of the squashfs image; ext4 images do not have one |
| `/usr/bin/ota` | the OTA command line tool; the LuCI page calls the same backend |
| `/www/luci-static/` | LuCI front-end assets |

## The two self-hosted feeds

| Feed | URL | Content | Signing |
| --- | --- | --- | --- |
| Plugin feed | `https://opkg.tatalvpai.vip/openwrt-25.12/<arch>/packages.adb` | LuCI plugins and tools | same EC P-256 key as the firmware |
| kmods feed | `https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb` | kernel modules bound to the exact kernel | same key |

Both lines are written into `distfeeds.list` on first boot; nothing to add by hand and no key to
import. The `<kernel>` in the kmods URL must equal `grep '^kernel=' /etc/apk/world`, otherwise kmod
installs fail — see `07-kmods.md`.

## Reading the version fields

| Field | Source | Example |
| --- | --- | --- |
| `VERSION` (`/etc/os-release`) | OpenWrt version | `25.12.6` |
| `build.json.version` | build date | `20261203` |
| `build_date` | Unix timestamp | `1796277443` |
| `device` | half of the OTA key | `x86_64` |

OTA compares **`build_date`**, not `VERSION`: several builds can share an OpenWrt version, and the
date string inside `VERSION` is only a hint.
