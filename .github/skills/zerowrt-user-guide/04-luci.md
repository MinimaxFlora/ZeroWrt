## LuCI 菜单地图

> **用途**：回答「某个设置在哪个页面」，以及每个页面大致负责什么。

| 菜单 | 主要功能 |
| --- | --- |
| **状态 → 概况** | 系统信息、内存、DHCP 租约、无线（如有） |
| **状态 → 防火墙** | 当前规则、连接跟踪、端口转发生效情况 |
| **状态 → 路由表 / 系统日志 / 内核日志** | 网络路径与日志 |
| **系统 → 系统** | 主机名、时区、语言、日志级别、NTP |
| **系统 → 管理权** | root 密码、SSH 访问、LuCI 访问控制 |
| **系统 → 软件包** | 搜索 / 安装 / 卸载（apk），显示源与版本 |
| **系统 → 启动项** | 服务自启、进程管理 |
| **系统 → 计划任务** | cron |
| **系统 → 挂载点** | 挂载磁盘、swap |
| **系统 → DiskMan** | 磁盘分区、扩容、格式化（第三方插件） |
| **系统 → 备份/刷机** | 配置备份、恢复、恢复出厂、手工刷固件 |
| **系统 → OTA Firmware Update** | 在线升级（本固件特有），见 `05-ota.md` |
| **网络 → 接口** | LAN/WAN、PPPoE、DHCP、IPv6 |
| **网络 → DHCP/DNS** | DHCP 地址池、静态租约、上游 DNS、hosts |
| **网络 → 主机名** | 静态 DNS 记录 |
| **网络 → 防火墙** | 区域、转发、端口转发、NAT、流量规则 |
| **网络 → 诊断** | ping / traceroute / nslookup |
| **服务 → PassWall / nikki / mosdns / Lucky / frpc / DDNS** | 各插件自己的页面 |
| **服务 → ttyd** | 网页终端（局域网内免登录） |

## 常用页面直达 URL

登录后可以直接改地址栏：

| 页面 | URL |
| --- | --- |
| OTA 在线升级 | `http://10.0.0.1/cgi-bin/luci/admin/system/ota` |
| OTA 配置 | `http://10.0.0.1/cgi-bin/luci/admin/system/ota/configuration` |
| 软件包 | `http://10.0.0.1/cgi-bin/luci/admin/system/package-manager` |
| 防火墙 | `http://10.0.0.1/cgi-bin/luci/admin/network/firewall` |
| 备份/刷机 | `http://10.0.0.1/cgi-bin/luci/admin/system/flash` |
| ttyd 终端 | `http://10.0.0.1/cgi-bin/luci/admin/services/ttyd` |

## 页面和命令的对应

| 页面操作 | 底层命令 | 配置文件 |
| --- | --- | --- |
| 改 LAN | `uci set network.lan.*` | `/etc/config/network` |
| 端口转发 | `uci add firewall redirect` | `/etc/config/firewall` |
| 装软件包 | `apk add` | `/etc/apk/world` |
| 在线升级 | `ota check / download / apply` | `/etc/config/ota`、`/etc/ota/build.json` |
| 备份配置 | `sysupgrade -b` | — |
| 恢复出厂 | `firstboot` | 清空 `/overlay` |

> LuCI 里改了不生效，多半是没点「保存并应用」。命令行 `uci commit` 之后记得 reload 对应服务，
> 例如 `/etc/init.d/network restart`、`/etc/init.d/firewall reload`。
