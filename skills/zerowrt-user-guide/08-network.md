## Network configuration

> **Purpose**: answer "how do I change the IP, open a port, set up DDNS, configure DNS". Only the
> firmware's own networking is covered here; proxy plugins (PassWall, nikki, ...) belong to their own
> documentation.

### 08.1 Interfaces

LuCI: **Network -> Interfaces**

| Interface | Purpose |
| --- | --- |
| LAN | internal network, default `10.0.0.1/24`, runs DHCP |
| WAN | uplink, DHCP / PPPoE / static |

Changing LAN from the CLI:

```sh
uci set network.lan.ipaddr='192.168.1.1'
uci set network.lan.netmask='255.255.255.0'
uci commit network
/etc/init.d/network restart
```

### 08.2 DHCP server

LuCI: **Network -> DHCP/DNS**

```sh
uci set dhcp.lan.start='100'
uci set dhcp.lan.limit='150'
uci set dhcp.lan.leasetime='12h'
uci commit dhcp
/etc/init.d/dnsmasq restart
```

Static leases: **Network -> DHCP/DNS -> Static Leases**, or a `config host` block in `/etc/config/dhcp`.

### 08.3 Port forwarding

LuCI: **Network -> Firewall -> Port Forwards**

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

- Upstream DNS: **Network -> DHCP/DNS -> Forwarders**, or the `list server` entries in `/etc/config/dhcp`
- Custom hosts: **Network -> Hostnames**
- When mosdns or smartdns is installed it takes over port 53; configure DNS in the plugin page instead

Test DNS:

```sh
nslookup www.baidu.com 127.0.0.1
cat /etc/resolv.conf
```

### 08.5 DDNS

LuCI: **Services -> Dynamic DNS**, supporting Cloudflare / GoDaddy / FreeDNS and more.
Three fields matter: the domain, the API token or user name, and the interface to track (usually `wan`).

### 08.6 IPv6

LuCI: **Network -> Interfaces -> LAN -> DHCP Server -> IPv6 Settings**.
If you do not need IPv6, disable it on WAN to avoid dual-stack issues with some proxy plugins.

### 08.7 Network diagnosis order

| Step | Command | What to look at |
| --- | --- | --- |
| 1 | `ip a` | does the interface have an address, is `br-lan` up |
| 2 | `ip route` | is the default route pointing at WAN |
| 3 | `ping 223.5.5.5` | does layer 3 work |
| 4 | `nslookup baidu.com 127.0.0.1` | does DNS work |
| 5 | `curl -I https://www.baidu.com` | does the application layer work |
| 6 | `nft list ruleset \| head -50` | any unexpected firewall rules |

With a proxy plugin enabled, steps 3 and 5 can be affected by routing rules — stop the plugin first and
test again before blaming the network.
