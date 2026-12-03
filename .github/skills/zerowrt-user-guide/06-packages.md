## 软件包与源

> **用途**：回答「怎么装插件、为什么搜不到、源怎么配、装完为什么不能用」。

### 06.1 包管理器

OpenWrt 25.12 用 **apk**（不是 opkg）。常用命令：

```sh
apk update                       # 刷新索引
apk search luci-app-               # 搜索
apk add luci-app-openlist2         # 安装
apk del luci-app-openlist2         # 卸载
apk info                           # 已安装列表
apk info -L luci-app-ota           # 某个包装了哪些文件
apk upgrade                        # 升级已安装包
```

24.10 及更早的固件用 `opkg`，命令语义相同（`opkg update` / `opkg install`）。

### 06.2 三个来源

`/etc/apk/repositories.d/distfeeds.list` 里每行一个索引地址：

| 源 | 作用 | 默认地址 |
| --- | --- | --- |
| 官方 feeds（base/luci/packages/routing/telephony/video） | 标准 OpenWrt 包 | 镜像站 `mirrors.cloud.tencent.com/openwrt/...` |
| 自建插件源 | 额外插件与工具 | `https://opkg.tatalvpai.vip/openwrt-25.12/<arch>/packages.adb` |
| 自建 kmods 源 | 与内核绑定的模块 | `https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb` |

官方 `targets` 源在首次启动时已被替换成 kmods 源；如果手工把 targets 行加回来，kmod 版本会和内核
不匹配。

### 06.3 装插件的完整流程

```sh
apk update                       # 必须，否则搜不到新包
apk search openlist              # 确认包名
apk add luci-app-openlist2       # 安装（依赖会自动装）
/etc/init.d/rpcd restart         # 让 LuCI 菜单刷新
```

装完刷新浏览器，菜单才会出现（LuCI 前端有缓存，必要时 Ctrl-F5）。

### 06.4 常见问题

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `apk add` 说找不到包 | 索引没更新，或包在自建源而源不可达 | `apk update`；`curl -I` 测源地址 |
| 签名错误 / UNTRUSTED | 公钥缺失或包不是这把钥匙签的 | 确认 `/etc/apk/keys/public-key.pem` 存在；从官方源重装 |
| 装完菜单没有 | LuCI 缓存 | `rm -rf /tmp/luci-*` 后刷新，或 `service rpcd restart` |
| 装了但启动失败 | 缺依赖或与内核不匹配 | `logread -e <服务名>`，kmod 类问题看 `07-kmods.md` |
| 空间不足 | overlay 太小 | 先扩容，见 `03-first-boot.md` |
| 升级固件后插件没了 | 新固件不等于旧 overlay | 重新 `apk add`，或把包名加进备份列表 |

### 06.5 备份已安装的包列表

```sh
apk info | sort > /etc/config/my-packages.txt
# 恢复时（升级固件后）
while read p; do apk add "$p"; done < /etc/config/my-packages.txt
```

放到 `/etc/config/` 下的文件会被 `sysupgrade` 备份保存。

### 06.6 换镜像

```sh
sed -i 's,mirrors.cloud.tencent.com,mirrors.ustc.edu.cn,g' /etc/apk/repositories.d/distfeeds.list
apk update
```

自建源不建议改，改了之后 kmods 可能对不上。
