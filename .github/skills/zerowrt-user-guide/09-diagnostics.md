## 诊断与恢复

> **用途**：回答「怎么查状态、怎么备份、怎么恢复出厂、怎么手工刷」。

### 09.1 一条命令取全部事实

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

用户在群里问问题时，先让他跑这段并把输出贴上来，比来回猜快得多。

### 09.2 日志

```sh
logread | tail -50              # 系统日志
logread -e ota                  # OTA 相关
logread -e apk                  # 包管理相关
dmesg | tail -50                # 内核日志
```

LuCI：**状态 → 系统日志** / **内核日志**。

### 09.3 源连通性

```sh
curl -sI https://ota.tatalvpai.vip/ota.json | head -3
curl -sI https://opkg.tatalvpai.vip/ | head -3
curl -sI https://kmod.tatalvpai.vip/ | head -3
apk update
```

三个都 200 且 `apk update` 无签名错误，说明源正常。

### 09.4 备份与恢复

```sh
# 备份（默认包含 /etc/config 和 sysupgrade 的保留列表）
sysupgrade -b /tmp/backup.tar.gz
# 恢复
sysupgrade -r /tmp/backup.tar.gz
```

备份文件在 `/tmp`，重启就没了，记得拷出来。LuCI：**系统 → 备份/刷机**。

### 09.5 恢复出厂

⚠️ 会清空所有配置（squashfs 镜像的 overlay 被擦除）。

```sh
firstboot -y && reboot
```

LuCI：**系统 → 备份/刷机 → 执行重置**。ext4 镜像没有 overlay 可重置，只能重刷镜像。

### 09.6 手工刷固件

**系统 → 备份/刷机 → 刷写新固件**，或在设备上：

```sh
sysupgrade -v /tmp/zerowrt-*.img.gz     # 保留配置
sysupgrade -n /tmp/zerowrt-*.img.gz     # 清空配置
```

刷之前 `sha256sum` 对一下，刷错文件可能起不来。

### 09.7 起不来怎么救

| 情况 | 办法 |
| --- | --- |
| 能进 LuCI | 用 OTA 或「刷写新固件」重刷 |
| 能 SSH 但 LuCI 坏 | `sysupgrade -v <镜像>` 重刷 |
| 完全进不去 | 拆盘用另一台机器写镜像，或用 U 盘启动后 `dd` 回去 |
| ext4 镜像系统损坏 | 只能重写镜像，数据无法保住 |

### 09.8 反馈问题时带上

- 版本：`grep VERSION= /etc/os-release`
- 构建时间：`cat /etc/ota/build.json`
- 现象：哪个页面、点了什么、报什么错（原文）
- 相关日志：`logread -e <关键词>`
- 09.1 那段输出
