# ZeroWrt

简体中文 · [English](README.md)

基于 [openwrt/openwrt](https://github.com/openwrt/openwrt) **25.12** 源码、由 GitHub Actions
自动编译的 **x86_64** 固件，**内置在线升级（OTA）**。成品镜像与更新索引发布在
[Releases](https://github.com/MinimaxFlora/ZeroWrt/releases)，下载站是
[ota.tatalvpai.vip](https://ota.tatalvpai.vip/)。

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release)](https://github.com/MinimaxFlora/ZeroWrt/releases)

## 文档

| 文档 | 内容 |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **给 AI / 新人**：5 分钟摸清结构、构建链路和硬约束 |
| [`docs/architecture.md`](docs/architecture.md) | 一次构建到底发生了什么（脚本、配置合并、打包） |
| [`docs/build.md`](docs/build.md) | 所有参数 / 环境变量 / 本地构建命令 |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF 补丁、olddefconfig hook、clang 内核 |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | `openwrt_caches` 缓存仓库、命名规则、顺序要求 |
| [`docs/ota.md`](docs/ota.md) | `ota.json` 结构和生成方式 |
| [`docs/release.md`](docs/release.md) | 产物清单、镜像命名、发布流程 |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 增强（fullcone / 自定义 nft） |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | 已知失败模式与结论（kconfig 交互提问、gcc16、clang…） |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | 怎么改代码、提交规范、三条硬规则 |
| [`SECURITY.md`](SECURITY.md) | 漏洞报告渠道 + 已知风险（公开的 apk 私钥） |
## 这个仓库是什么

这里是**编译配置**，不是 OpenWrt 源码副本。构建时工作流会拉取
[openwrt/openwrt](https://github.com/openwrt/openwrt)，用 [`zerowrt/build.sh`](zerowrt/build.sh)
打补丁、换软件源，再按配置编译并发布到 Release。脚本布局参照
[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)。

- 源码：`openwrt/openwrt`，`release` 用最新的 `v25.12.x` tag，`snapshot` 跟 `openwrt-25.12` 分支
- 内核：**6.12**
- 目标：`x86/64`（generic，EFI），产物 `*-squashfs-combined-efi.img.gz`
- 工具链：**gcc 14 / 15 / 16** 可选（默认 15），musl
- 构建：GitHub Actions，每周五 18:00 UTC 定时 + 手动触发
- 默认地址 `10.0.0.1`，用户名 `root`，密码 `password`（首次登录后请立刻改掉）

## 包含什么

| 分类 | 内容 |
| --- | --- |
| 代理 / 分流 | PassWall、PassWall2（nftables TProxy）、nikki（mihomo-meta）、sing-box、Xray-core、shadowsocks-rust、ShadowsocksR-libev、simple-obfs、v2ray-plugin、microsocks、ipt2socks、dns2socks、Haproxy、geoview |
| DNS | mosdns、smartdns、chinadns-ng、v2ray-geoip / geosite，分流开箱可用 |
| 服务 | OpenList2、Lucky、frpc、ZeroTier、WireGuard、Samba4、SQM（CAKE）、DDNS（Cloudflare / GoDaddy / FreeDNS）、USB 打印机、AirConnect、qBittorrent |
| 存储 | DiskMan、btrfs / XFS / exFAT / F2FS 工具、parted、smartmontools、zram-swap |
| 系统 | ttyd（局域网免登录）、Argon 与 Brutal 主题（默认 Brutal）、nano、yq、coreutils、Docker |
| 升级 | **luci-app-ota**：检查、SHA256 校验下载、`sysupgrade -T` 预检、保留配置安装，另带命令行 `ota` |

以上插件均编译了简体中文语言包。

## 下载与安装

1. 到 [Releases](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) 或
   [下载站](https://ota.tatalvpai.vip/) 取最新镜像。
2. 写入硬盘或 U 盘（EFI 启动）：

   ```sh
   # Linux / macOS
   gunzip -c zerowrt-x86-64-generic-squashfs-combined-efi.img.gz | sudo dd of=/dev/sdX bs=4M status=progress
   ```

   Windows 下用 balenaEtcher 或 Rufus（DD 模式）写解压后的 `.img`。

3. 启动设备，浏览器打开 <http://10.0.0.1/>，SSH 用 `root` / `password`。
4. 磁盘比镜像大时扩容：**系统 → Disk Man** 选中根分区执行扩容（或 `cfdisk` + `resize2fs` /
   `mkfs.f2fs`），然后重启。

刷机前请用 Release 里的 `sha256sums.txt` 校验镜像。

## 在线升级（OTA）

固件内置 [luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota) 和默认索引地址，
装好之后不需要 U 盘就能升级：

- LuCI → **系统 → OTA Firmware Update（在线升级）**
- 页面读取 `/etc/ota/build.json` 的构建时间与索引里的条目比较
- 下载完成后强制校验 SHA256，并用 `sysupgrade -T` 预检镜像，不合格直接丢弃
- 安装默认保留配置（`sysupgrade` 保留设置）

命令行等价操作：

```sh
ota info                  # 本机固件信息 + 上次检查结果
ota check                 # 拉取索引并比较版本
ota download              # 后台开始下载
ota status                # 以 JSON 输出进度
ota apply --keep 1        # 安装，保留配置
```

索引在 <https://ota.tatalvpai.vip/ota.json>（schema 2，一台设备一个 key；x86 用 `x86_64+efi`）。
GitHub 下载慢可以在 **在线升级 → 配置** 里换加速站，默认 `gh-proxy.tatalvpai.vip`。

### OTA 是怎么接起来的

每次构建都会把自己的身份写进固件，并生成一条索引：

| 产物 | 由谁生成 | 作用 |
| --- | --- | --- |
| `/etc/ota/build.json` | `zerowrt/build.sh` 调 `luci-app-ota/tools/embed_ota_meta.py` | 设备 key、目标平台、构建时间 |
| `/etc/uci-defaults/90-luci-app-ota` | 同上（`--api-url`） | 默认索引地址（仅在未配置时写入，用户改过的值优先） |
| `ota.json`（Release 附件） | [`zerowrt/scripts/gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | 合并所有设备的索引 |
| `ota.json`（站点） | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) 的定时工作流 | 设备实际拉取的那份 |

设备 key 必须两边一致：x86 是 `x86_64` 加 `+efi` 启动变体，路由器用 profile 名
（例如 `ruijie_rg-x60-new`）。

## 自己编译

1. Fork 本仓库。
2. 改 [`zerowrt/25-config-musl-x86`](zerowrt/25-config-musl-x86)（目标平台/分区）、
   [`zerowrt/25-config-common`](zerowrt/25-config-common)（软件包）或
   [`zerowrt/scripts/`](zerowrt/scripts)（源码补丁、额外软件源）。
3. 运行 **Actions → Build release → Run workflow**，可选参数：

   | 参数 | 说明 |
   | --- | --- |
   | `device` | 设备，目前只有 `x86_64` |
   | `version` | `release`（最新 v25.12.x tag）或 `snapshot-25.12`（跟随分支） |
   | `gcc_version` | `14` / `15` / `16` |
   | `ccache` | 是否启用 ccache |
   | `build_options` | 额外开关，默认 `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y`（和 sbwml 完全一致；BBRv3 无条件内置，不需要开关） |
   | `lan_addr` / `root_password` | 默认 LAN 地址与 root 密码 |
   | `release_tag` | 发布到哪个 tag，留空则 release→`X86_64`、snapshot→`X86_64-snapshot` |

4. 产物发布到对应 Release tag（默认 `X86_64`），构建日志在 Actions 运行记录里。

本地编译（Linux）：

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

### 内核补丁：BBRv3 + LRNG + BTF

接线方式对齐 [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)：补丁本体放在
仓库里，由 [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) 用
`pushd` + `curl -Os` 逐个落到 `target/linux/generic/` 下，文件名前缀决定应用顺序。

| 补丁 | 落盘位置 | 作用 |
| --- | --- | --- |
| `010-bbr3-0001…0020`（20 个） | `backport-6.12/` | 原地把 `net/ipv4/tcp_bbr.c` 升级成 **BBRv3** |
| `011-LRNG-0000…0029`（30 个） | `hack-6.12/` | Linux 随机数新实现 **LRNG**；内核选项由 `01` 写进 `config-6.12` |
| `990-btf-…`、`991-skip-…` | `hack-6.12/` | 关掉 BTF 模块告警、跳过 `struct module` 尺寸校验 |

**三组都是默认无条件应用的**（和 r4s 一样），没有任何开关。`ENABLE_LRNG=y` 负责在 `01` 里
把 LRNG 的内核选项写进 `config-6.12`，并关掉老的 `urandom-seed` / `urngd`。

补丁来源是 [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) 的 6.12 系列（固定在 commit
`21d65ea`），命名改成 r4s 的 `010-bbr3-` / `011-LRNG-` 前缀，方便和上游对照。

几个要点：

- **BBRv3 不新增配置符号**。补丁把算法名保留成 `bbr`，所以配置侧仍然是
  `CONFIG_TCP_CONG_BBR`（由 `CONFIG_PACKAGE_kmod-tcp-bbr=y` 拉出来，
  [`25-config-common`](zerowrt/25-config-common) 里本来就有），
  `/etc/sysctl.d/12-tcp-bbr.conf` 里那句 `net.ipv4.tcp_congestion_control=bbr` 生效时跑的就是 v3。
- **LRNG 必须放 `hack/`**。这一套里 `0026~0029` 是 undo/revert 补丁，要回退 OpenWrt 自带的
  backport，只有在 backport → pending → hack 的最后一步应用才成立。
- **6.12 这套必须带 `011-LRNG-0000`**（scheduler backport）：实测不带它时
  `011-LRNG-0012` 在 linux-6.12.118 上直接 `Hunk #1 FAILED at 9`。所以清单和他的 6.18 版
  （0001~0025）不同，0000 与 0026~0029 都保留。
- **LRNG 的内核选项必须写进 `config-6.12`，不能用 `CONFIG_KERNEL_LRNG`**。
  `generic-25.12/0006` 的确给 OpenWrt 加了 `config KERNEL_LRNG` 和 `Kernel/Configure` hook，
  但 OpenWrt 会先用 awk 把 `.config` 里的 `CONFIG_KERNEL_*` 转成 `CONFIG_*` 写进内核
  `.config.target`，hook 又往 `.config.set` 追加一遍 `CONFIG_LRNG=y` —— **重复符号**会让 kconfig
  打印 `warning: override: reassigning to symbol LRNG` 并 `* Restart config...*` 进入交互提问，
  CI 没有 stdin，最后死在 `KMSAN ... (NEW)` → `scripts/kconfig/Makefile:85: syncconfig Error 1`
  （2026-11-30 的构建就是这么失败的）。所以 `01` 直接写 `config-6.12`，`.config` 里不出现
  `CONFIG_KERNEL_LRNG`。`01` 还会在 `Kernel/Configure` 末尾插一步 `$(KERNEL_MAKE) olddefconfig`（把内核 `.config` 补全，syncconfig 就没有"新符号"可问），`build.sh` 的内核编译另外加了 `yes "" | make ...` 兜底，万一还有别的
  重复符号触发交互提问，用默认值答过去。
- 两者都是整棵内核级别的改动，**会明显拉长内核编译时间**。真要临时关掉，得在
  [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) 里把对应的
  `pushd …/curl …/popd` 段注释掉（没有给它们做开关，就是为了和 r4s 保持一致）。

### 内核用 clang 编译（KERNEL_CLANG_LTO）

`generic-25.12/0005-kernel-Add-support-for-llvm-clang-compiler.patch` 是这套东西的基础，它改了三处：

| 文件 | 改动 |
| --- | --- |
| `config/Config-devel.in` | 新增 `CONFIG_KERNEL_CC`（string，默认 `$(TARGET_CC)`，只在 `DEVEL` 下可见） |
| `include/kernel.mk` | `KERNEL_CC?=$(call qstrip,$(CONFIG_KERNEL_CC))`；值里含 `clang` 时给 `KERNEL_MAKE_FLAGS` 追加 `LD="ld.lld" LLVM=1 LLVM_IAS=1`（`clang-18` 这种会推导成 `ld.lld-18`） |
| `include/package.mk` | 含 `clang` 时 `MAKE := $(KERNEL_MAKE)`，让 out-of-tree kmod 也走同一套 flags |

所以 `build.sh` 在 `KERNEL_CLANG_LTO=y` 时只写三行 `.config`：

```ini
CONFIG_KERNEL_CC="clang"          # 开了 ccache 就是 "ccache clang"
CONFIG_EXTRA_OPTIMIZATION=""      # OpenWrt 默认的 -falign-functions=32 是 gcc 专用，clang 会报错
# CONFIG_PACKAGE_kselftests-bpf is not set   # 这个包在 clang 下编不过
```

依赖三件事：`CONFIG_DEVEL=y`（build.sh 会写）、主机上有 `clang` + `ld.lld`（工作流用
`MinimaxFlora/actions@install-llvm` 装 clang 22）、内核支持 `LLVM=1`（6.12 支持）。

clang 模式下 [`05-fix-source.sh`](zerowrt/scripts/05-fix-source.sh) 还要处理三个"被 clang 编到"的包
（补丁都在 [`zerowrt/patch/clang/`](zerowrt/patch/clang)）：

| 补丁 | 作用 |
| --- | --- |
| `linux-atm/openwrt-fix-build-with-clang.patch` | 0005 在 clang 模式下把 `MAKE` 换成 `$(KERNEL_MAKE)`，而 linux-atm 把 `kernel.mk` include 在 `package.mk` 之前，顺序反了编不过；补丁把该行挪到后面 |
| `macremapper/100-macremapper-fix-clang-build.patch` | 模块 Makefile 不会自动带 clang 的 `CC`/`LD`，补上 `CC=$(KERNEL_CC) LD=ld.lld` |
| `netatop/900-fix-build-with-clang.patch` | 内核模块的 `-Wstrict-prototypes` 在 clang 下报错，加 `ccflags-y += -Wno-strict-prototypes`（作为源码补丁放进包的 `patches/`） |

> 后两个是**你这份配置特有的需求**：`25-config-musl-x86` 开了 `CONFIG_ALL_KMODS=y` +
> `CONFIG_ALL_NONSHARED=y`，实测 `CONFIG_PACKAGE_kmod-macremapper=m`、`CONFIG_PACKAGE_kmod-netatop=m`
> 都会被编；sbwml 的配置没有开 `ALL_*`，所以他的仓库里这两个补丁其实没被任何脚本用到。

> 名字叫 CLANG_LTO，实际做的是**把内核换成 clang/LLVM 工具链编译**，并没有打开内核 LTO。
> 真要 ThinLTO 还得在内核配置里加 `CONFIG_LTO_CLANG_THIN=y`，那个组合更容易踩坑，这里按
> r4s 的做法没开。

### generic-25.12 系列补丁

[`00-prepare_base.sh`](zerowrt/scripts/00-prepare_base.sh) 开头会按编号顺序打 15 个补丁
（来源同上，整套放在 [`zerowrt/patch/generic-25.12/`](zerowrt/patch/generic-25.12)）：

| 编号 | 内容 |
| --- | --- |
| 0001 / 0002 | 加 UPX 工具、rootfs 支持 UPX 压缩（根目录有 `upx_list.txt` 时生效） |
| 0003 | UCI 配置文件保持可读写 |
| 0004 | 支持从本地源安装 kmod |
| 0005 | kernel 支持 clang 编译（`CONFIG_KERNEL_CC` + `LLVM=1`） |
| 0006 | **已裁剪**：只保留 `config KERNEL_LRNG` 定义，删掉往 `kernel-defaults.mk` 追加 `CONFIG_LRNG*` / BTF 的 hunk（那会让 choice 符号重复 → kconfig 交互提问） |
| 0007 | 补 linux 6.11 缺的 config |
| 0008 | meson 交叉编译 platform 变量 |
| 0009 / 0011 | squashfs4 支持 lz4/zstd，镜像支持 squashfs-zstd |
| 0010 | PREEMPT_RT（aarch64 / x86_64） |
| 0012 | 始终收集 module symvers |
| 0013 | 工具链支持 GCC 16 |
| 0014 / 0015 | mold 升到 2.41.0、默认构建 lz4 |

`ENABLE_UPX=y` 会把 [`zerowrt/generic/upx_list.txt`](zerowrt/generic/upx_list.txt) 放到源码根目录，
UPX 补丁就会按这个清单压缩对应二进制（默认不开）。

### 与 sbwml/r4s_build_script 的补丁对照

把 r4s 五个脚本里 222 条 `$mirror/...` 引用逐条比对过，结论如下。

**已经移植、我们实际会用到的**

| r4s 里的路径 | 在 ZeroWrt 的位置 | 由谁应用 |
| --- | --- | --- |
| `patch/generic-25.12/0001…0015` | [`zerowrt/patch/generic-25.12/`](zerowrt/patch/generic-25.12) | `00` 按编号顺序 |
| `patch/kernel-6.18/{bbr3,lrng,btf}` | [`zerowrt/patch/kernel-6.12/`](zerowrt/patch/kernel-6.12) | `01`（内容用 6.12 版，命名照他） |
| `patch/packages-patches/clang/{linux-atm,macremapper,netatop}` + netatop 的 `$(MAKE)`→`$(KERNEL_MAKE)` | [`zerowrt/patch/clang/`](zerowrt/patch/clang) | `05`（仅 `KERNEL_CLANG_LTO=y`） |
| `patch/target-modify_for_aarch64_x86_64.patch` | [`zerowrt/patch/`](zerowrt/patch/target-modify_for_aarch64_x86_64.patch) | `00`（`CPU_CFLAGS` → `-O2 -mtune=generic`） |
| `patch/openwrt-6.x/500-world-regd-5GHz.patch` | [`zerowrt/patch/wireless-regdb/`](zerowrt/patch/wireless-regdb) | `00`（放开 5G/6G 的 NO-IR，覆盖上游同名补丁） |
| `patch/key2.tar.gz` | [`zerowrt/patch/key2.tar.gz`](zerowrt/patch/key2.tar.gz) | `build.sh`（密钥是我们自己的） |
| `openwrt/nginx/*`、`openwrt/files/root/*`、`openwrt/files/etc/sysctl.d/*`、`openwrt/generic/config-*` | `zerowrt/nginx/`、`zerowrt/files/`、`zerowrt/generic/` | `00` |
| `patch/luci/applications/{luci-app-frpc,luci-app-natmap}` | [`zerowrt/patch/frpc/`](zerowrt/patch/frpc)、[`zerowrt/patch/natmap/`](zerowrt/patch/natmap) | `02` |

**跳过：上游 25.12 本来就有，他只是在镜像**

| r4s 路径 | 原因 |
| --- | --- |
| `patch/openwrt-6.x/x86/patches-6.18/{100,103}` | 上游 `target/linux/x86/patches-6.12/` 里同名文件**逐字节相同**（我 diff 过） |
| `patch/openwrt-6.x/modules/*.mk`（28 个） | 就是这个目录 `package/kernel/linux/modules/` 的上游文件，他是整份镜像 |
| `patch/openwrt-6.x/x86/{config-6.18,64/config-6.18}` | 我们 6.12 用上游自带 `config-6.12` |
| `patch/openwrt-6.x/musl/990-add-typedefs-…` | musl 1.2.5 已含那两个 typedef（之前验证过） |
| `patch/openwrt-6.x/perf/Makefile`、`packages-patches/kselftests-bpf/Makefile` | 我们不编 perf，`kselftests-bpf` 在 clang 下还主动关掉 |

**跳过：6.18 专属 / 不是 x86 的板子 / 没启用的功能**

| r4s 路径 | 原因 |
| --- | --- |
| `patch/kernel-6.18/**`（60 个：lrng/linux-rt/net 601/952/953/982/983、arm64 cpuinfo、`openwrt/linux-6.18-target-linux-generic.patch`） | 我们是 **6.12**，这些是 6.18 内核改动；LRNG/BBRv3 已用 6.12 版补齐 |
| `patch/packages-patches/{cryptodev-linux,jool,ovpn-dco,libpfring,nat46/102,rtpengine,ubootenv-nvram,v4l2loopback,gpio-button-hotplug,gpio-nct5104d}/…6.18…` | 都是给 6.18 的适配；25.12 的 feed 对 6.12 已修好。实测其中大部分包根本没被选中 |
| `04-fix_kmod.sh` 里 `xtables-addons` / `coova-chilli` / `dmx_usb_module` 的 fork 替换 | 实测这三个包在你的配置里**没有选中**（`<不在配置里>` / `is not set`），不需要 |
| `patch/mt76/**`（Makefile + 15 个补丁 + MT7927 固件） | 他的 mt76 是 6.18 + MT7927 新硬件；我们 6.12 用上游 mt76（`kmod-mt76x2`、`kmod-mt7921e` 实测会被编，上游支持 6.12） |
| `patch/firewall4/**`（fullcone / shortcut-fe / 自定义 nft）、`patch/luci/0001~0008`（UI 改造） | 功能增强，默认没开；需要的话单独提 |
| `patch/{dpdk,pcre,apk,opkg,sqm-scripts,coremark,glibc,netifd,rtc}/**`、`files/sbin/emmc-install`、`tags/kernel-6.18` | 对应功能/板子没启用（DPDK 我们只用 `dpdk-tools` 软件包，不编他的 dpdk 源码补丁） |

### 已知：这些包在 clang 内核下编不过（不影响镜像）

`build.sh` 的内核编译带 `IGNORE_ERRORS="n m"`，所以个别包编译失败**不会**中断构建。
2026-11-30 那次成功构建（run `46308929973`）里，下面 8 个包失败被跳过，它们都**不在镜像里**
（664 个包的 manifest 里没有），固件本身是完整的：

| 包 | 推测原因 |
| --- | --- |
| `xtables-addons` / `coova-chilli` / `dmx_usb_module` | clang 编内核模块，sbwml 是换成自己的 fork 解决的 |
| `rtl8812au-ct` / `rtl8852au` / `rtl8822cs` | Realtek 驱动对 clang 不友好，sbwml 直接标 `@BROKEN` |
| `jool` | 6.12 内核 API 适配 |
| `sqlite3` | 待查（日志已通过 artifact `*-logs` 上传） |

处理方式二选一：在 `25-config-musl-x86` 里把这几个包显式 `is not set`，或按 sbwml 的 fork / `@BROKEN`
方式修。构建日志现在会作为 `x86_64-X86_64-logs` artifact 上传，方便定位。

### apk 签名密钥

[`zerowrt/patch/key2.tar.gz`](zerowrt/patch/key2.tar.gz) 里是**本项目自己的** EC P-256 密钥（不是
sbwml 的）：

| 文件 | 用途 |
| --- | --- |
| `private-key.pem` | `apk mkndx --sign` 给 `packages.adb` 签名 |
| `public-key.pem` | 由 `package/base-files` 装进固件的 `/etc/apk/keys/`，设备只信任它 |
| `kmod-sign` | 重打包 kmod 时重建并签名索引的脚本（`bash kmod-sign <包目录>`） |

原理在 `rules.mk` 里写死了：`BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem`、
`BUILD_KEY_APK_PUB=$(TOPDIR)/public-key.pem`，所以 `build.sh` 只要把这两个文件解到源码树根目录，
`CONFIG_SIGNED_PACKAGES`（默认 y，`build.sh` 检测到私钥时会显式写进 `.config`）就会让
`package/Makefile` 的 `apk mkndx --sign` 用你的私钥签名。

换一套钥匙（在本机 Linux/macOS 上执行）：

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key2.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ 私钥在仓库里，等于任何拿到它的人都能签出你的固件会信任的包。仓库建议保持 private，
> 或者把 `key2.tar.gz` 换成 GH secret / private release 资产再让 `build.sh` 去取。

工具链单独放在 **[MinimaxFlora/openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches)**
里预编译，命名规则：

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

`BUILD_FAST=y` 时 `build.sh` 会先尝试下载对应的包（release tag `openwrt-25.12`），
命中就跳过 30~50 分钟的工具链编译；没命中会打印一行提示并退回完整编译，不会让构建失败。
换地址用 `ZEROWRT_TOOLCHAIN_URL` 覆盖。

### 关于 gcc 16

25.12 源码自带 gcc 14/15，gcc 16 需要
[`zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch)，
这个补丁由 `00-prepare_base.sh` 无条件应用（和上游 sbwml 的做法一致）。另外
[`05-fix-source.sh`](zerowrt/scripts/05-fix-source.sh) 会针对 gcc 15/16 补上 xl2tpd、elfutils、
libwebsockets、bash 的兼容补丁。`build.sh` 在 `make defconfig` 之后会校验 `.config` 里
确实选中了请求的 gcc 版本，选不上就立刻报错，不会静默按默认版本编译。

## 目录结构

```
.github/workflows/build-release.yml   # 构建 → 打包 → 生成 ota.json → 发布 Release
build.sh                              # 入口(转发到 zerowrt/build.sh)
zerowrt/
  build.sh                            # 真正干活: 拉源码/feeds/打补丁/配 .config/编译
  scripts/
    00-prepare_base.sh                # generic-25.12 补丁、基础系统、驱动、Nginx、默认配置
    01-prepare_base-mainline.sh       # AutoCore、kernel vermagic、BBRv3/LRNG/BTF 内核补丁
    02-prepare_package.sh             # 软件包、主题、OTA 插件
    05-fix-source.sh                  # gcc 15/16、LTO、mold、musl 修补
    10-custom.sh                      # 个人自定义钩子(可选)
    gen_ota_index.py                  # 由固件目录生成/合并 ota.json
  25-config-musl-x86                  # x86_64 平台配置
  25-config-common                    # 通用软件包配置
  generic/                            # bpf / lto / mold / dpdk / wwan / upx_list 片段
  files/                              # 打进固件的文件(banner、bashrc、sysctl)
  nginx/                              # LuCI 的 nginx 配置模板
  patch/
    kernel-6.12/bbr3/                 # BBRv3 补丁 20 个 (010-bbr3-*)
    kernel-6.12/lrng/                 # LRNG 补丁 30 个 (011-LRNG-*)
    kernel-6.12/btf/                  # BTF 告警/尺寸校验 2 个 (990/991)
    generic-25.12/                    # openwrt 通用补丁 15 个 (0001~0015)
    key2.tar.gz                       # apk 签名密钥 (私钥/公钥/kmod-sign 脚本)
    frpc/ natmap/                     # LuCI 插件补丁
tags/openwrt-tag.sh                   # 抓取最新 v25.12.x tag
tags/v25                              # 当前使用的 tag 版本号
```

## 常见问题

**只有 EFI 镜像？** 对。x86 只出 `combined-efi`，Release 里没有传统 BIOS 镜像，请用 UEFI 启动。

**磁盘比镜像大。** 首次启动后用 DiskMan 扩容 overlay 分区（或 `cfdisk` + `resize2fs` /
`mkfs.f2fs`）。

**怎么改 LAN 地址？** LuCI → 网络 → 接口 → LAN，或 `uci set network.lan.ipaddr=...`。

**OTA 提示「索引中没有适用于此设备的固件」。** 说明设备 key 没有对上：看 OTA 页面里的
*Device key*，确认它在 <https://ota.tatalvpai.vip/ota.json> 里存在；也可以在
在线升级 → 配置里手动指定。

**想加一台新设备？** 在 `zerowrt/` 放一份 `25-config-musl-<device>`，在 `build.sh` 的
`case "$device"` 里加一项、把设备名加进 `SUPPORTED_BOARDS`，再在
`.github/workflows/build-release.yml` 的 `device` 选项里加一项。

## 致谢

基于 [openwrt/openwrt](https://github.com/openwrt/openwrt)，脚本结构参考
[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)。软件包来自 PassWall、
[nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)、
[sbwml](https://github.com/sbwml)（mosdns、openlist2、diskman、airconnect、golang/rust）、
[gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky)、
[jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) 与
[luci-theme-brutal](https://github.com/MinimaxFlora/luci-theme-brutal)。各组件的许可证随上游，
本仓库的脚本按现状提供，不附带任何担保。
