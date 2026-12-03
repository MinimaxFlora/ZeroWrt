## LuCI menu map

> **Purpose**: answer "which page holds this setting" and what each page is responsible for.

| Menu | Main purpose |
| --- | --- |
| **Status -> Overview** | system info, memory, DHCP leases, wireless (if any) |
| **Status -> Firewall** | active rules, connection tracking, whether a port forward took effect |
| **Status -> Routes / System log / Kernel log** | network paths and logs |
| **System -> System** | hostname, timezone, language, log level, NTP |
| **System -> Administration** | root password, SSH access, LuCI access control |
| **System -> Software** | search / install / remove packages (apk), shows feeds and versions |
| **System -> Startup** | service autostart, running processes |
| **System -> Scheduled Tasks** | cron |
| **System -> Mount Points** | mount disks, swap |
| **System -> DiskMan** | partition and expand disks (bundled plugin) |
| **System -> Backup / Flash Firmware** | config backup, restore, factory reset, manual flash |
| **System -> OTA Firmware Update** | online update (specific to this firmware), see `05-ota.md` |
| **Network -> Interfaces** | LAN/WAN, PPPoE, DHCP, IPv6 |
| **Network -> DHCP/DNS** | DHCP pool, static leases, upstream DNS, hosts |
| **Network -> Hostnames** | static DNS records |
| **Network -> Firewall** | zones, forwarding, port forwards, NAT, traffic rules |
| **Network -> Diagnostics** | ping / traceroute / nslookup |
| **Services -> PassWall / nikki / mosdns / Lucky / frpc / DDNS** | each plugin's own page |
| **Services -> ttyd** | web terminal (no login prompt on the LAN) |

## Direct URLs

Once logged in you can edit the address bar:

| Page | URL |
| --- | --- |
| OTA update | `http://10.0.0.1/cgi-bin/luci/admin/system/ota` |
| OTA configuration | `http://10.0.0.1/cgi-bin/luci/admin/system/ota/configuration` |
| Software | `http://10.0.0.1/cgi-bin/luci/admin/system/package-manager` |
| Firewall | `http://10.0.0.1/cgi-bin/luci/admin/network/firewall` |
| Backup / flash | `http://10.0.0.1/cgi-bin/luci/admin/system/flash` |
| ttyd terminal | `http://10.0.0.1/cgi-bin/luci/admin/services/ttyd` |

## Page to command mapping

| UI action | Underlying command | Config file |
| --- | --- | --- |
| change LAN | `uci set network.lan.*` | `/etc/config/network` |
| port forward | `uci add firewall redirect` | `/etc/config/firewall` |
| install a package | `apk add` | `/etc/apk/world` |
| online update | `ota check / download / apply` | `/etc/config/ota`, `/etc/ota/build.json` |
| back up config | `sysupgrade -b` | — |
| factory reset | `firstboot` | wipes `/overlay` |

> A change that does not take effect is usually a missing "Save & Apply". After `uci commit`, reload
> the service too: `/etc/init.d/network restart`, `/etc/init.d/firewall reload`.
