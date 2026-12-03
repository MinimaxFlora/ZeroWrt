## 在线升级（OTA）

> **用途**：回答「有没有新版本、怎么升级、升级失败怎么办」。这是本固件最常用的功能。

### 05.1 原理

```
设备 /etc/ota/build.json          OTA 索引 https://ota.tatalvpai.vip/ota.json
  device  = x86_64       ──┐
  build_date = 1796277443 ──┤  按候选键匹配，取 build_date 最新的一条
                            └─►  比较 build_date → 是否需要更新
                                        │
                                   下载镜像 → 校验 SHA256 → sysupgrade -T 预检
                                        │
                                   保留配置刷写 → 自动重启
```

设备键由 `device` + 引导变体组成：`x86_64+efi` 或 `x86_64+bios`。索引里没有这两个键，页面就会报
「索引中没有适用于此设备的固件」。

### 05.2 图形界面

**系统 → OTA Firmware Update**

1. 点「检查」→ 显示远端版本、构建时间、大小
2. 有新版本时点「下载」
3. 下载完点「开始安装」，默认保留配置
4. 设备自动重启，页面会自己重连

### 05.3 命令行

```sh
ota info              # 本机版本、构建时间、设备键、上次检查结果
ota check             # 拉索引并比较，关注 matched_key / newer
ota download          # 后台下载
ota status            # JSON 进度：state / received / total
ota apply --keep 1    # 安装并保留配置（--keep 0 则清空配置）
ota cancel            # 取消下载
```

`ota apply` 约 1 秒内就会返回，真正刷写在后台跑；随后设备重启，SSH 断开是**正常现象**，
不是失败。

### 05.4 索引地址与加速

默认索引 `https://ota.tatalvpai.vip/ota.json`，默认下载加速 `https://gh-proxy.tatalvpai.vip`。
改它们：

```sh
uci set ota.@ota[0].api_url='https://ota.tatalvpai.vip/ota.json'
uci set ota.@ota[0].download_proxy='https://gh-proxy.tatalvpai.vip'
uci commit ota
```

也可以手动指定设备键（索引缺键时的临时办法）：

```sh
uci set ota.@ota[0].device='x86_64'
uci commit ota
```

### 05.5 报错对照表

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| 页面全是「—」，提示「OTA 后台没有响应」 | `/usr/bin/ota` 没有执行权限（旧镜像 644） | `chmod 755 /usr/bin/ota`，再 `ota info` 验一下；这是固件构建的 bug，应反馈 |
| 「索引中没有适用于此设备的固件」 | 设备键在索引里不存在 | 看页面上的 Device key，对照 <https://ota.tatalvpai.vip/ota.json>；等索引刷新或手动指定 `device` |
| `newer: false` 但确实有新构建 | 命中了旧条目，或索引还没刷新 | 编译完成后索引要几分钟才更新；再查一次，见 `09-diagnostics.md` |
| 下载卡住 / 很慢 | GitHub 线路 | 换 `download_proxy`，或直接从下载站下镜像手工刷 |
| 点「开始安装」报错但设备重启后确实升级了 | 旧版插件刷写时阻塞了调用 | 等重启完成；新版已改为后台执行 |
| 升级后设置丢了 | 用了 `--keep 0` / `sysupgrade -n` | 用备份恢复，或重新配置；下次用 `--keep 1` |
| 升级后装不上插件 | 源没刷新 | `apk update`，见 `06-packages.md` |

### 05.6 升级前建议

1. 备份配置：**系统 → 备份/刷机 → 生成备份**，或 `sysupgrade -b /tmp/backup.tar.gz`
2. 确认磁盘空间够（镜像约 260 MB，解压后更大）
3. 尽量在空闲时段升级，升级期间不要断电
