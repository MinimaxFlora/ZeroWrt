<div align="center">

<p align="center">
  <img src="docs/assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 25.12 · GCC 14/15/16 · BBRv3 + LRNG kernel · built-in OTA</b><br>
  基于 OpenWrt 25.12 源码、由 GitHub Actions 全自动编译的 <b>x86_64</b> 固件，内置在线升级。
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/MinimaxFlora/ZeroWrt/openwrt-25.12?color=purple)](https://github.com/MinimaxFlora/ZeroWrt/commits/openwrt-25.12)

[![Kernel](https://img.shields.io/badge/kernel-6.12-informational)](#-深入内核)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%C2%B7%20EFI-informational)](#-下载与安装)
[![Toolchain](https://img.shields.io/badge/toolchain-gcc%2014%20%7C%2015%20%7C%2016-informational)](#-自己编译)
[![OTA](https://img.shields.io/badge/OTA-luci--app--ota-brightgreen)](https://github.com/MinimaxFlora/luci-app-ota)

简体中文 · [English](README.md) · [日本語](README_ja.md) · [한국어](README_ko.md)

[**下载固件**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) ·
[**下载站**](https://ota.tatalvpai.vip/) ·
[**更新索引**](https://ota.tatalvpai.vip/ota.json) ·
[**插件源**](https://opkg.tatalvpai.vip/) ·
[**kmods 源**](https://kmod.tatalvpai.vip/) ·
[**文档**](docs/README.md)

</div>

---

## ✨ 亮点

| | |
| --- | --- |
| 🧠 **内核** | 6.12 + **BBRv3**（20 个补丁原地升级）+ **LRNG**（30 个补丁）+ BTF 修正，默认全部启用 |
| ⚙️ **工具链** | gcc **14 / 15 / 16** 随选，musl；可选 **clang/LLVM** 编内核（`KERNEL_CLANG_LTO`） |
| 🚀 **构建** | GitHub Actions 每周五定时 + 手动；`BUILD_FAST` 命中预编译工具链可省 30~50 分钟 |
| 🔄 **OTA** | 内置 `luci-app-ota`：检测 → 下载（SHA256 强校验）→ `sysupgrade -T` 预检 → 保留配置升级 |
| 📦 **软件源** | 自建 **opkg 插件源** 与 **kmods 源**，固件首次启动自动写入 `distfeeds.list` |
| 🔐 **签名** | 插件索引、kmods 索引、固件内置公钥使用**同一把** EC P-256 密钥 |
| 📚 **文档** | `docs/` 下 10 篇，从架构到踩坑记录，命令可直接复制 |

## 📦 下载与安装

1. 到 [**Releases**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) 或 [**下载站**](https://ota.tatalvpai.vip/) 取最新镜像
2. 校验后写入硬盘 / U 盘（EFI 启动）：

   ```sh
   sha256sum -c sha256sums.txt                              # 先校验
   gunzip -c zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz \
     | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

   Windows 下用 balenaEtcher 或 Rufus（**DD 模式**）写解压后的 `.img`。

3. 启动设备，浏览器打开 <http://10.0.0.1/>，SSH 用 `root` / `password`

   > 首次登录后请立刻改密码（`passwd`），或在编译时用 `root_password` 参数指定。

4. 磁盘比镜像大时扩容：**系统 → DiskMan** 选根分区 *扩容*（或 `cfdisk` + `resize2fs`），重启生效

## 🔄 在线升级（OTA）

固件内置 [luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota)，装好之后不需要 U 盘：

- LuCI → **系统 → OTA Firmware Update**
- 读 `/etc/ota/build.json` 的构建时间，与 <https://ota.tatalvpai.vip/ota.json> 里的条目比较
- 下载完强制校验 SHA256，并用 `sysupgrade -T` 预检，不合格直接丢弃
- 安装默认保留配置

命令行等价：

```sh
ota info            # 本机信息 + 上次检查结果
ota check           # 拉索引并比较（关注 matched_key / newer）
ota download        # 后台下载
ota status          # JSON 进度
ota apply --keep 1  # 安装并保留配置
```

> GitHub 下载慢？在 **在线升级 → 配置** 里换加速站，默认 `gh-proxy.tatalvpai.vip`。

<details>
<summary><b>OTA 是怎么接起来的</b></summary>

| 产物 | 由谁生成 | 作用 |
| --- | --- | --- |
| `/etc/ota/build.json` | `build.sh` 调 `luci-app-ota/tools/embed_ota_meta.py` | 设备 key、目标平台、构建时间 |
| `ota.json`（Release 附件） | [`gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | 合并本设备条目 |
| `ota.json`（站点） | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) | 设备实际拉取的那份 |

每次编译成功会自动 `repository_dispatch` 触发站点的 `Update OTA index` 工作流。
设备端在所有候选 key 中取 **build_date 最新** 的条目，详见 [`docs/ota.md`](docs/ota.md)。

</details>

## 🧩 内置软件

| 分类 | 内容 |
| --- | --- |
| 代理 / 分流 | PassWall、PassWall2（nftables TProxy）、nikki（mihomo-meta）、sing-box、Xray-core、shadowsocks-rust、SSR-libev、simple-obfs、v2ray-plugin、microsocks、ipt2socks、dns2socks、Haproxy、geoview |
| DNS | mosdns、smartdns、chinadns-ng、v2ray-geoip / geosite，分流开箱可用 |
| 服务 | OpenList2、Lucky、frpc、ZeroTier、WireGuard、Samba4、SQM（CAKE）、DDNS（Cloudflare / GoDaddy / FreeDNS）、USB 打印机、AirConnect、qBittorrent |
| 存储 | DiskMan、btrfs / XFS / exFAT / F2FS 工具、parted、smartmontools、zram-swap |
| 系统 | ttyd（局域网免登录）、Argon 与 Brutal 主题（默认 Brutal）、nano、yq、coreutils、Docker |
| 升级 | **luci-app-ota** + 命令行 `ota` |

主界面均已编译简体中文语言包。

## 🛠 自己编译

1. Fork 本仓库
2. 改配置：[`25-config-musl-x86`](zerowrt/25-config-musl-x86)（平台）、[`25-config-common`](zerowrt/25-config-common)（软件包）或 [`zerowrt/scripts/`](zerowrt/scripts)
3. **Actions → Build release → Run workflow**

| 参数 | 说明 |
| --- | --- |
| `device` | 设备，目前只有 `x86_64` |
| `version` | `release`（最新 v25.12.x tag）或 `snapshot-25.12`（跟分支） |
| `gcc_version` | `14` / `15` / `16` |
| `ccache` | 是否启用 ccache |
| `build_options` | 默认 `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y` |
| `lan_addr` / `root_password` | 默认 LAN 地址与 root 密码 |
| `release_tag` | 留空则 release→`X86_64`、snapshot→`X86_64-snapshot` |

编译成功后自动：发布固件 → 发 `kmod-snapshot` → 触发 [openwrt_core](https://github.com/MinimaxFlora/openwrt_core) 与 [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website)。

本地编译（Linux）：

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

## 🔬 深入内核

<details>
<summary><b>BBRv3 + LRNG + BTF：补丁怎么落盘</b></summary>

接线方式对齐 [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)：补丁放在仓库里，
由 [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) 用 `pushd` + `curl -Os`
逐个落到 `target/linux/generic/`，文件名前缀决定应用顺序。

| 补丁 | 落盘位置 | 作用 |
| --- | --- | --- |
| `010-bbr3-0001…0020` | `backport-6.12/` | 原地把 `net/ipv4/tcp_bbr.c` 升级成 **BBRv3** |
| `011-LRNG-0000…0029` | `hack-6.12/` | **LRNG** 随机数实现；内核选项由 `01` 写进 `config-6.12` |
| `990-btf-…`、`991-skip-…` | `hack-6.12/` | 关掉 BTF 模块告警、跳过 `struct module` 尺寸校验 |

三组**默认无条件应用**。BBRv3 不新增配置符号（算法名仍是 `bbr`）；LRNG 必须放 `hack/`
（`0026~0029` 是回退 OpenWrt 自带 backport 的补丁），且选项要写进 `config-6.12`——
写成 `CONFIG_KERNEL_LRNG` 会产生重复符号，让 kconfig 进交互提问，CI 直接卡死。

</details>

<details>
<summary><b>clang 编内核（KERNEL_CLANG_LTO）</b></summary>

[`generic-25.12/0005`](zerowrt/patch/generic-25.12) 新增 `CONFIG_KERNEL_CC`，并在值含 `clang` 时给
`KERNEL_MAKE_FLAGS` 追加 `LD="ld.lld" LLVM=1 LLVM_IAS=1`。`build.sh` 只写三行：

```ini
CONFIG_KERNEL_CC="clang"          # 开 ccache 则 "ccache clang"
CONFIG_EXTRA_OPTIMIZATION=""      # -falign-functions=32 是 gcc 专用
# CONFIG_PACKAGE_kselftests-bpf is not set
```

顺带修三个被 clang 编到的包：`linux-atm`、`macremapper`、`netatop`（补丁在
[`zerowrt/patch/clang/`](zerowrt/patch/clang)）。

> 名字叫 CLANG_LTO，实际是**用 clang 编内核**，没有开内核 LTO。

</details>

<details>
<summary><b>apk 签名密钥（key.tar.gz）</b></summary>

[`zerowrt/patch/key.tar.gz`](zerowrt/patch/key.tar.gz) 里是**本项目自己的** EC P-256 密钥：

| 文件 | 用途 |
| --- | --- |
| `private-key.pem` | `apk mkndx --sign` 给 `packages.adb` 签名 |
| `public-key.pem` | 由 `package/base-files` 装进固件 `/etc/apk/keys/` |
| `kmod-sign` | 重打包 kmod 时重建并签名索引 |

`rules.mk` 里写死 `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem`，所以 `build.sh` 只要把它解到源码树
根目录，`CONFIG_SIGNED_PACKAGES` 就会用你的私钥签名。**插件源与 kmods 源用的是同一把钥匙。**

换钥匙：

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ 私钥在仓库里 = 拿到它的人能签出你的固件会信任的包。建议仓库保持 private，或改用 secret。

</details>

<details>
<summary><b>工具链缓存 / gcc 16 / 已知编不过的包</b></summary>

工具链预编译在 [openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches)：

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

`BUILD_FAST=y` 时先尝试下载（tag `openwrt-25.12`），命中跳过 30~50 分钟；没命中退回完整编译，
不会失败。换地址用 `ZEROWRT_TOOLCHAIN_URL`。

gcc 16 需要 [`0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12)，
`build.sh` 在 `make defconfig` 后会校验 `.config` 真的选中了请求的版本，选不上立即报错。

`IGNORE_ERRORS="n m"` 让个别包失败不中断构建；`xtables-addons`、`coova-chilli`、`rtl8812au-ct`、
`rtl8852au`、`rtl8822cs`、`jool` 等在 clang 下可能被跳过（不在镜像里，不影响固件完整性）。

</details>

## 📚 文档

| 文档 | 内容 |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **给 AI / 新人**：5 分钟摸清结构、构建链路和硬约束 |
| [`docs/architecture.md`](docs/architecture.md) | 一次构建到底发生了什么 |
| [`docs/build.md`](docs/build.md) | 所有参数 / 环境变量 / 本地构建 |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF、olddefconfig hook、clang 内核 |
| [`docs/ota.md`](docs/ota.md) | 索引结构、设备键匹配、OTA 全链路 |
| [`docs/kmods.md`](docs/kmods.md) | 自建 kmods 源：vermagic、签名、发布、同步 |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | 缓存仓库、命名规则、顺序 |
| [`docs/release.md`](docs/release.md) | 产物清单、镜像命名、发布流程 |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 增强（fullcone / 自定义 nft） |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | 已知失败模式与结论 |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | 提交规范与三条硬规则 |
| [`SECURITY.md`](SECURITY.md) | 漏洞报告 + 已知风险 |

## ❓ 常见问题

<details><summary><b>用 EFI 还是传统 BIOS？</b></summary>

两种都有。UEFI 选 `*-squashfs-combined-efi.img.gz`（推荐），传统 BIOS 选
`*-squashfs-combined.img.gz`；另外还有 `ext4-*` 变体和只有 rootfs 的镜像。
</details>

<details><summary><b>磁盘比镜像大？</b></summary>

首次启动后用 DiskMan 扩容 overlay（或 `cfdisk` + `resize2fs` / `mkfs.f2fs`）。
</details>

<details><summary><b>OTA 提示「索引中没有适用于此设备的固件」？</b></summary>

设备 key 没对上。看 OTA 页面里的 *Device key*，确认它在
<https://ota.tatalvpai.vip/ota.json> 中存在；也可以在 **在线升级 → 配置** 里手动指定。
</details>

<details><summary><b>想加一台新设备？</b></summary>

放一份 `zerowrt/25-config-musl-<device>`，在 `build.sh` 的 `case "$device"` 里加一项、
把设备名加进 `SUPPORTED_BOARDS`，再在 `.github/workflows/build-release.yml` 的 `device` 选项里加一项。
</details>

## 🙏 鸣谢 ![](https://img.shields.io/badge/-跪谢各大佬-FFFFFF.svg)

下面这些是**这份构建真的会去拉**的项目（扫 `zerowrt/scripts/*` 里的 `git clone` 和补丁来源统计出来的），
用了谁就谢谁：

| 项目 | 在这里提供了什么 |
| --- | --- |
| [openwrt/openwrt](https://github.com/openwrt/openwrt) 与 `luci` / `packages` / `routing` / `telephony` / `video` | 整个基础源码树和所有上游软件包 |
| [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) | 脚本结构、补丁组织方式、kmods 打包、`key.tar.gz` 这一套 |
| [sbwml](https://github.com/sbwml)（40 多个仓库） | PassWall 合集（`openwrt_helloworld`）、mosdns、openlist2、diskman、dockerman、golang/rust、各类网卡驱动、autocore |
| [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) | BBRv3 与 LRNG 补丁（6.12 系列） |
| [Openwrt-Passwall/openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall) | PassWall / PassWall2 |
| [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | nikki（mihomo-meta） |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon 主题 |
| [eamonxg](https://github.com/eamonxg) | aurora / shadcn 主题及其配置插件 |
| [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky) | Lucky |
| [kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf) | vmlinux BTF |
| [anothaDev](https://github.com/anothaDev) · [itsmaiGe](https://github.com/itsmaiGe) · [NXN-MAX](https://github.com/NXN-MAX) · [zzsj0928](https://github.com/zzsj0928) · [mrjoechen](https://github.com/mrjoechen) | 其余 LuCI 主题（vantage / 7dollar / Athena / liquid / carbon） |
| [UnblockNeteaseMusic](https://github.com/UnblockNeteaseMusic) · [timsaya](https://github.com/timsaya) | 网易云解锁、Bandix |

| [OpenWrt](https://github.com/openwrt/openwrt) | [sbwml](https://github.com/sbwml/r4s_build_script) | [QiuSimons](https://github.com/QiuSimons/YAOF) | [PassWall](https://github.com/Openwrt-Passwall/openwrt-passwall) |
| :-------------: | :-------------: | :-------------: | :-------------: |
| <img width="100" src="https://avatars.githubusercontent.com/u/2528830?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/16485166?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/45143996?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/253070042?v=4"/> |
| [nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | [Argon](https://github.com/jerrykuku/luci-theme-argon) | [aurora](https://github.com/eamonxg/luci-theme-aurora) | [Lucky](https://github.com/gdy666/luci-app-lucky) |
| <img width="100" src="https://avatars.githubusercontent.com/u/198439251?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/9485680?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/114069097?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/2849711?v=4"/> |

## 📄 声明

各组件的许可证随上游。本仓库的脚本按现状提供，不附带任何担保；刷机有风险，请自行评估。
