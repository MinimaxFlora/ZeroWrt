## 首次配置

> **用途**：回答「刚刷完要做什么、密码怎么改、磁盘怎么扩容、时区不对」。

### 03.1 登录并改密码

- LuCI：<http://10.0.0.1/>，`root` / `password`
- SSH：`ssh root@10.0.0.1`

改密码（两条命令等价）：

```sh
passwd
# 或
echo -e "newpass\nnewpass" | passwd root
```

也可以在编译时用 `root_password` 参数指定默认密码。

### 03.2 改 LAN 地址

LuCI：**网络 → 接口 → LAN → 编辑 → IPv4 地址**

```sh
uci set network.lan.ipaddr='192.168.1.1'
uci commit network
/etc/init.d/network restart
```

改完要用新地址访问，DHCP 客户端需要重新获取。

### 03.3 磁盘扩容（重要）

镜像按原样写入，256G 的盘刷完还是原来那么点空间。squashfs 镜像的可写部分是 **overlay**。

**图形界面**：系统 → DiskMan → 选中根分区（`/dev/sda2`）→ *扩容* → 确认 → 重启。

**命令行**：

```sh
lsblk                       # 确认根分区，通常 /dev/sda2
cfdisk /dev/sda             # 把 sda2 拉满，写入，退出
resize2fs /dev/sda2         # 扩文件系统；f2fs 用 mount -o remount,resize /dev/sda2
df -h /
```

只跑几个容器、用不了几个 G 的可以不动，overlay 会按需占用剩余空间。

### 03.4 时区与时间

固件默认 `Asia/Shanghai`（CST-8）。

```sh
uci set system.@system[0].timezone='CST-8'
uci set system.@system[0].zonename='Asia/Shanghai'
uci commit system
```

时间不对先看 NTP：**系统 → 系统 → 时间同步**，或 `ntpd -q -p ntp.aliyun.com`。

### 03.5 界面与主题

默认主题 Brutal，可选 Argon：

```sh
uci set luci.main.mediaurlbase='/luci-static/argon'
uci commit luci
```

### 03.6 主机名与语言

```sh
uci set system.@system[0].hostname='ZeroWrt'
uci commit system
```

语言在 **系统 → 系统 → 语言和界面** 里切换（中文语言包已内置）。

### 03.7 第一步建议做的事

| 顺序 | 动作 | 为什么 |
| --- | --- | --- |
| 1 | 改 root 密码 | 默认密码是公开的 |
| 2 | 扩容 overlay | 空间不够装插件 |
| 3 | 设 LAN 地址 | 避免和光猫/上级路由冲突 |
| 4 | `apk update` 跑一次 | 确认两个自建源可用，见 `06-packages.md` |
| 5 | 检查 OTA 能不能用 | 见 `05-ota.md`；以后再升级不用 U 盘 |
