## 网络配置

> **用途**：回答「怎么改 IP、怎么开端口、怎么做 DDNS、DNS 怎么设」。这里只讲固件自带的网络功能，
> 代理插件（PassWall / nikki 等）属于各自插件的范围。

### 08.1 接口

LuCI：**网络 → 接口**

| 接口 | 作用 |
| --- | --- |
| LAN | 内网，默认 `10.0.0.1/24`，开 DHCP |
| WAN | 外网，DHCP / PPPoE / 静态 |

命令行改 LAN：

```sh
uci set network.lan.ipaddr='192.168.1.1'
uci set network.lan.netmask='255.255.255.0'
uci commit network
/etc/init.d/network restart
```

### 08.2 DHCP 服务

LuCI：**网络 → DHCP/DNS**

```sh
uci set dhcp.lan.start='100'
uci set dhcp.lan.limit='150'
uci set dhcp.lan.leasetime='12h'
uci commit dhcp
/etc/init.d/dnsmasq restart
```

静态租约：**网络 → DHCP/DNS → 静态地址**，或在 `/etc/config/dhcp` 加 `config host`。

### 08.3 端口转发

LuCI：**网络 → 防火墙 → 端口转发**

```sh
uci add firewall redirect
uci set firewall.@redirect[-1].name='web'
uci set firewall.@redirect[-1].src='wan'
uci set firewall.@redirect[-1].src_dport='8080'
uci set firewall.@redirect[-1].dest='lan'
uci set firewall.@redirect[-1].dest_ip='192.168.1.10'
uci set firewall.@redirect[-1].dest_port='80'
uci set firewall.@redirect[-1].proto='tcp'
uci commit firewall
/etc/init.d/firewall reload
```

### 08.4 DNS

- 上游 DNS：**网络 → DHCP/DNS → 转发**，或 `/etc/config/dhcp` 的 `list server`
- 自定义 hosts：**网络 → 主机名**
- 用了 mosdns / smartdns 插件时，53 端口会被它们接管，改 DNS 要在插件页面里改

测 DNS：

```sh
nslookup www.baidu.com 127.0.0.1
cat /etc/resolv.conf
```

### 08.5 DDNS

LuCI：**服务 → 动态 DNS**，支持 Cloudflare / GoDaddy / FreeDNS 等。
关键三项：域名、用户名/API Token、要同步的接口（一般 `wan`）。

### 08.6 IPv6

LuCI：**网络 → 接口 → LAN → DHCP 服务器 → IPv6 设置**。
不需要 IPv6 时直接在 WAN 关掉，避免部分代理插件出现双栈问题。

### 08.7 网络排查顺序

| 步骤 | 命令 | 看什么 |
| --- | --- | --- |
| 1 | `ip a` | 接口有没有 IP，`br-lan` 是否 up |
| 2 | `ip route` | 默认路由是否指向 WAN |
| 3 | `ping 223.5.5.5` | 三层通不通 |
| 4 | `nslookup baidu.com 127.0.0.1` | DNS 通不通 |
| 5 | `curl -I https://www.baidu.com` | 应用层通不通 |
| 6 | `nft list ruleset \| head -50` | 防火墙有没有异常规则 |

代理插件开着时，第 3、5 步的结果可能受分流规则影响——排查前先在插件页面停用，再测一次。
