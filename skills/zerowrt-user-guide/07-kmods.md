## 内核模块（kmod）

> **用途**：回答「怎么装 kmod、为什么提示内核不匹配、kmods 源是什么」。这是自编译固件最容易踩的坑。

### 07.1 为什么 kmod 必须匹配内核

Linux 内核模块和内核是**严格绑定**的：同一个模块，换个内核版本或换个编译选项（vermagic 变化），
加载就会报 `invalid module format`。OpenWrt 的 kmod 包因此带着精确的版本号。

ZeroWrt 的内核版本形如：

```
6.12.112~946ca38f89a6f46ad5abc7df4327b90d-r1
└─ 内核版本 ─┘└──── vermagic（编译指纹）────┘└发布号┘
```

固件里 `grep '^kernel=' /etc/apk/world` 得到的就是这一串，官方 targets 源的 kmod 一定对不上，
所以固件自带一份与之对应的 kmods 源。

### 07.2 kmods 源怎么对应

`distfeeds.list` 里那行：

```
https://kmod.tatalvpai.vip/25.12/targets/x86/64/6.12.112~946ca38f...-r1/packages.adb
                                            └──── 与 kernel 包版本完全一致 ────┘
```

中间那段目录名就是内核版本。换内核 = 换目录，旧源的 kmod 全部失效。

### 07.3 安装 kmod

```sh
grep '^kernel=' /etc/apk/world              # 先确认本机内核
apk update
apk search kmod-tcp-bbr                     # 搜索
apk add kmod-tcp-bbr                        # 安装
```

装完通常要加载模块：

```sh
modprobe tcp_bbr
lsmod | grep bbr
```

持久化在 `/etc/modules.d/`（或由包自带的启动脚本处理）。

### 07.4 排错

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `apk add kmod-xxx` 找不到包 | 源里的内核目录与本机不一致 | `grep '^kernel=' /etc/apk/world` 必须等于 URL 里的目录名；不一致说明固件和源不配套 |
| `invalid module format` | 模块不是这个内核编的 | 同上；不要混用别的固件的 kmod |
| 源 404 | 新构建替换了目录，旧目录被删除 | 升级固件到对应版本，或等新构建 |
| `modprobe: module not found` | 包装了但没加载 | 检查 `/etc/modules.d/`，手动 `modprobe` |
| `apk update` 报找不到 kmods 索引 | 源不可达 | `curl -sI <URL>` 测连通性，换网络或用镜像 |

### 07.5 判断固件与源是否配套

```sh
# 本机内核
grep '^kernel=' /etc/apk/world

# 源里的目录
grep -o 'targets/x86/64/[^/]*' /etc/apk/repositories.d/distfeeds.list

# 两者必须一致
```

不一致通常是：用旧固件配新源，或者手工改过 `distfeeds.list`。

### 07.6 自己编的内核也能装 kmod

ZeroWrt 每次构建都会把本次的 kmod 目录发布成 `kmod-snapshot` 并同步到站点，
所以用官方构建的固件、以及按仓库文档自己编译的固件，都能从对应目录安装 kmod。
机制见仓库文档 `docs/kmods.md`。
