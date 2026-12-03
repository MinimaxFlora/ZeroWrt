## First boot configuration

> **Purpose**: answer "what should I do right after flashing, how do I change the password, how do I
> expand the disk, why is the timezone wrong".

### 03.1 Log in and change the password

- LuCI: <http://10.0.0.1/>, `root` / `password`
- SSH: `ssh root@10.0.0.1`

Change it (either form):

```sh
passwd
# or non-interactive
echo -e "newpass\nnewpass" | passwd root
```

A different default can be baked in at build time with the `root_password` input.

### 03.2 Change the LAN address

LuCI: **Network -> Interfaces -> LAN -> Edit -> IPv4 address**

```sh
uci set network.lan.ipaddr='192.168.1.1'
uci commit network
/etc/init.d/network restart
```

After the change the box answers on the new address, and DHCP clients must renew their lease.

### 03.3 Expand the disk (important)

The image is written as-is, so a 256 GB SSD still shows the original small rootfs. With a squashfs
image the writable part is the **overlay**.

**Web UI**: System -> DiskMan -> select the root partition (`/dev/sda2`) -> *Expand* -> confirm -> reboot.

**CLI**:

```sh
lsblk                       # find the root partition, usually /dev/sda2
cfdisk /dev/sda             # grow sda2 to fill the disk, write, quit
resize2fs /dev/sda2         # ext4; for f2fs use mount -o remount,resize /dev/sda2
df -h /
```

If you only need a few GB for containers, leave it alone — the overlay grows into free space on demand.

### 03.4 Timezone and clock

The default is `Asia/Shanghai` (CST-8).

```sh
uci set system.@system[0].timezone='CST-8'
uci set system.@system[0].zonename='Asia/Shanghai'
uci commit system
```

If the clock is wrong, check NTP first: **System -> System -> Time synchronization**, or
`ntpd -q -p ntp.aliyun.com`.

### 03.5 Theme

Brutal is the default; Argon is included:

```sh
uci set luci.main.mediaurlbase='/luci-static/argon'
uci commit luci
```

### 03.6 Hostname and language

```sh
uci set system.@system[0].hostname='ZeroWrt'
uci commit system
```

Language lives in **System -> System -> Language and Style** (the Chinese language pack is built in).

### 03.7 Recommended first steps

| Order | Action | Why |
| --- | --- | --- |
| 1 | change the root password | the default one is public |
| 2 | expand the overlay | plugins need space |
| 3 | set the LAN address | avoid clashing with the upstream router |
| 4 | run `apk update` once | proves both self-hosted feeds work, see `06-packages.md` |
| 5 | check that OTA works | after that, upgrades need no USB stick, see `05-ota.md` |
