## 系统组成

> **用途**：回答「这固件是什么、由什么组成、东西放在哪」。理解这张图，后面所有问题都容易定位。

```
┌──────────────────────────────────────────────────────────────┐
│  LuCI (nginx + ucode)          http://10.0.0.1/              │
│   ├── 系统 → OTA Firmware Update   ← luci-app-ota            │
│   ├── 系统 → 软件包 / DiskMan / 备份                            │
│   └── 网络 / 服务 / 状态                                        │
└───────────────┬──────────────────────────────────────────────┘
                │ uci / apk / ubus
┌───────────────▼──────────────────────────────────────────────┐
│  /etc/config/*              UCI 配置（所有页面设置存这里）        │
│  /etc/apk/repositories.d/distfeeds.list   软件源清单            │
│  /etc/apk/keys/public-key.pem             信任的公钥            │
│  /etc/ota/build.json                      构建信息（OTA 用它比较）│
│  /overlay                                  可写层（squashfs 镜像）│
└───────────────┬──────────────────────────────────────────────┘
                │
    ┌───────────┴────────────┬──────────────────────┐
    ▼                        ▼                      ▼
 官方 feeds              自建插件源              自建 kmods 源
 (镜像站上的 base/luci…)  opkg.tatalvpai.vip     kmod.tatalvpai.vip
                          openwrt-25.12/<arch>   25.12/targets/x86/64
                                                 /<内核版本>~<vermagic>-r1
```

## 关键路径

| 路径 | 作用 |
| --- | --- |
| `/etc/config/network` | 接口、IP、DHCP |
| `/etc/config/firewall` | 防火墙、端口转发 |
| `/etc/config/ota` | OTA 的索引地址、下载加速、是否保留配置 |
| `/etc/ota/build.json` | 本机固件身份：`version`、`device`、`build_date` |
| `/etc/apk/repositories.d/distfeeds.list` | 所有软件源，每行一个 `packages.adb` |
| `/etc/apk/keys/` | 信任的公钥，自建源的公钥就在这里 |
| `/etc/apk/world` | 已安装包的清单，`kernel=` 那行就是内核版本 |
| `/overlay` | squashfs 镜像的可写层；ext4 镜像没有它 |
| `/usr/bin/ota` | OTA 命令行工具，LuCI 页面也是调它 |
| `/www/luci-static/` | LuCI 前端静态文件 |

## 两个自建源

| 源 | 地址 | 内容 | 签名 |
| --- | --- | --- | --- |
| 插件源 | `https://opkg.tatalvpai.vip/openwrt-25.12/<arch>/packages.adb` | LuCI 插件、工具（ipk→apk 转换后的包） | 与固件同一把 EC P-256 公钥 |
| kmods 源 | `https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb` | 与内核严格绑定的内核模块 | 同上 |

两行由固件首次启动时自动写入 `distfeeds.list`，不需要手动添加，也不需要导入公钥。
kmods 那行的 `<kernel>` 必须等于 `grep '^kernel=' /etc/apk/world`，否则装 kmod 会失败，见 `07-kmods.md`。

## 版本号怎么读

| 字段 | 来源 | 例子 |
| --- | --- | --- |
| `VERSION`（`/etc/os-release`） | OpenWrt 版本 | `25.12.6` |
| `build.json.version` | 构建日期 | `20261203` |
| `build_date` | Unix 时间戳 | `1796277443` |
| `device` | OTA 密钥的一半 | `x86_64` |

OTA 判断新旧用的是 **`build_date`**，不是 `VERSION`：同一天可能有多次构建，日期相同就看
`VERSION` 里的日期串。
