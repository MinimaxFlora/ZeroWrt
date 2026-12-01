# Firewall4 增强补丁

这套补丁让 `firewall4`（nftables 前端）支持：

- **fullcone NAT**（nft 的 `fullcone` 表达式）
- **BCM fullcone**（Broadcom 的 `bcm-fullconenat`）
- **flow offload 修复**
- **自定义 nft 规则**（LuCI 里可以手写 nft 语句）

来源：sbwml 的 **master 分支**（25.12 版）。他的 `linux-6.12` 分支里那套 `luci-24.10`
补丁是给 24.10 写的，对 25.12 的 `firewall4`/`luci` 有一半打不上，所以这里用的是 25.12 版本。

## 文件

```
zerowrt/patch/firewall4/
  100-openwrt-firewall4-add-custom-nft-command-support.patch   # 树级 -p1
  firewall4_patches/
    001-fix-fw4-flow-offload.patch
    999-01-firewall4-add-fullcone-support.patch
    999-02-firewall4-add-bcm-fullconenat-support.patch
  libnftnl/
    0001-libnftnl-add-fullcone-expression-support.patch
    0002-libnftnl-add-brcm-fullcone-support.patch
  nftables/
    0001-nftables-add-fullcone-expression-support.patch
    0002-nftables-add-brcm-fullconenat-support.patch
  luci-25.12/
    0001-luci-app-firewall-add-nft-fullcone-and-bcm-fullcone-.patch
    0002-luci-app-firewall-add-shortcut-fe-option.patch
    0003-luci-app-firewall-add-ipv6-nat-option.patch
    0004-luci-add-firewall-add-custom-nft-rule-support.patch
    0005-luci-app-firewall-add-natflow-offload-support.patch
    0006-luci-app-firewall-enable-hardware-offload-only-on-de.patch
    0007-luci-app-firewall-add-fullcone6-option-for-nftables-.patch
```

## 怎么应用（`00-prepare_base.sh` 里）

| 目标 | 动作 |
| --- | --- |
| `package/network/config/firewall4` | 3 个补丁放进 `patches/`；源码镜像 `$(PROJECT_GIT)/project` → `https://github.com/openwrt` |
| 树根 | `100-openwrt-...custom-nft-command-support.patch` 用 `patch -p1`（它同时给 firewall4 加了一个包内补丁 `100-fw4-add-custom-nft-command-support.patch`） |
| `package/libs/libnftnl` | 2 个补丁放进 `patches/` |
| `package/network/utils/nftables` | 2 个补丁放进 `patches/` |
| `feeds/luci` | 8 个补丁在 `feeds/luci` 下 `patch -p1`（0008 是我们自己加的，见下） |

补丁按文件名顺序由 OpenWrt 逐个应用，`999-02` 依赖 `999-01`、`nftables/0002` 依赖 `0001`，
所以**不能单独挑一个打**。

## 验证记录（改这些补丁前先重跑一遍）

| 目标 | 版本 | 结果 |
| --- | --- | --- |
| `firewall4` | `b6e5157`（v25.12.6 的 `PKG_SOURCE_VERSION`） | 001 → 999-01 → 999-02 累积应用 **全部 OK** |
| `libnftnl` | 1.3.1 | 0001 → 0002 **OK** |
| `nftables` | 1.1.6 | 0001 → 0002 **OK** |
| `luci` | `openwrt-25.12` | 0001…0007 **全部 OK** |
| 树根 100 补丁 | v25.12.6 | `patch -p1` **OK**，内嵌包内补丁对 `firewall4@b6e5157` **OK** |

复验方法：

```bash
# firewall4
git clone https://github.com/openwrt/firewall4
git -C firewall4 checkout b6e5157527d361f99ad52eaa6da273cb0f2dfd59
for p in zerowrt/patch/firewall4/firewall4_patches/*.patch; do
  (cd firewall4 && patch -p1 --dry-run < "../$p") || echo "FAIL $p"
done

# luci
git clone -b openwrt-25.12 https://github.com/openwrt/luci
for p in zerowrt/patch/firewall4/luci-25.12/*.patch; do
  (cd luci && patch -p1 --dry-run < "../$p") || echo "FAIL $p"
done
```

## LuCI 开关的可见性

`luci-app-firewall` 的这些开关用 `L.hasSystemFeature()` 门控：

```js
if (L.hasSystemFeature('fullcone')) { ... }
if (L.hasSystemFeature('shortcutfe')) { ... }
if (L.hasSystemFeature('natflow')) { ... }
```

上游 luci-base 的 `getFeatures` 里没有这几个键（只有 `firewall4 / offloading / ipv6 / zram / mptcp …`），
所以这些选项默认是隐藏的。本仓库**不再**额外改 `getFeatures`（那属于改上游行为，
而且会让没装对应模块的固件也显示开关）；要显示就在自己的 luci 里加 feature，
或者直接用 `uci set firewall.@zone[0].fullcone4=1` 之类的方式配置。

## 后端包（00 里一起 clone）

| 目录 | 来源 | 提供的包 |
| --- | --- | --- |
| `package/new/nft-fullcone` | `git.cooluc.com/sbwml/nft-fullcone` | `kmod-nft-fullcone`（nft `fullcone` 表达式） |
| `package/new/nat6` | `github.com/sbwml/packages_new_nat6`（`openwrt-25.12`） | `nat6`（IPv6 NAT 辅助） |
| `package/new/natflow` | `github.com/sbwml/package_new_natflow` | `kmod-natflow` |
| `package/new/shortcut-fe` | `git.cooluc.com/sbwml/shortcut-fe` | `kmod-shortcut-fe` / `kmod-fast-classifier` |

`25-config-common` 里默认打开了 `CONFIG_PACKAGE_kmod-nft-fullcone=y`；
`natflow` / `shortcut-fe` / `nat6` 默认没有 `=y`（需要的话自己加到 config 里），
它们的内核模块会由 `CONFIG_ALL_KMODS=y` 编出来，只是不装进镜像。

## 内核侧补丁（`01` 里，来自 r4s 的 linux-6.12 分支）

```
zerowrt/patch/kernel-6.12/net/
  601-netfilter-export-udp_get_timeouts-function.patch          # SFE 需要
  952-net-conntrack-events-support-multiple-registrant.patch    # SFE + bcm-fullcone 需要
  953-net-patch-linux-kernel-to-support-shortcut-fe.patch       # SHORTCUT_FE
  982-add-bcm-fullcone-support.patch                            # bcm-fullcone
  983-add-bcm-fullcone-nft_masq-support.patch                   # bcm-fullcone 的 nft_masq
```

全部放进 `target/linux/generic/hack-6.12/`（在 backport/pending 之后应用），
并在 `target/linux/generic/config-6.12` 里加：

```
CONFIG_NF_CONNTRACK_CHAIN_EVENTS=y
CONFIG_SHORTCUT_FE=y
```

**953 做过适配**：原补丁在 `include/linux/skbuff.h` 的 hunk 上下文是 6.18 的
（`unreadable:1;` 后面直接是 `#if defined(CONFIG_NET_SCHED)...`），而 6.12.112 里
中间多了 `__u8 tc_depth:2;`。已按 6.12.112 的真实上下文重写该 hunk（起始行 1010）。

实测（linux-6.12.112 源码，按文件名顺序累积）：5 个补丁 **全部 OK**，无 `.rej`。

## 运行时还需要什么

补丁只让 `firewall4`/`nftables`/`libnftnl` 认识 `fullcone` 语句、让 LuCI 露出开关。
要真的生效还需要：

- **`kmod-nft-fullcone`** — 已加（`package/new/nft-fullcone` + config 默认 `=y`）
- 可选：`kmod-natflow` / `kmod-shortcut-fe` / `kmod-fast-classifier` / `nat6` —
  包已经 clone 进来，但默认没装；要用就在 `25-config-common` 里加 `CONFIG_PACKAGE_...=y`

> **bcm-fullcone**：内核侧 982/983 已加，但还需要 `libnftnl`/`nftables` 的补丁（已加）
> 和 `CONFIG_NF_CONNTRACK_CHAIN_EVENTS=y`（已在 `01` 里追加）。
> **shortcut-fe**：内核侧 601/952/953 已加，包在 `package/new/shortcut-fe`。

## 为什么「流量卸载类型」里没有 Shortcut-FE / Natflow

`luci-app-firewall` 里这两个选项是用系统特性门控的：

```js
if (L.hasSystemFeature('shortcutfe')) { o.value('3', _("Shortcut-FE flow offloading"), …); }
if (L.hasSystemFeature('natflow'))    { o.value('4', _("Natflow offloading"), …); }
```

而 **上游 luci-base 的 `getFeatures` 里没有 `shortcutfe` / `natflow` 这两个键**
（grep 整个 `openwrt/luci@openwrt-25.12` 为 0 命中），所以 `if` 永远是 false。

另外 `firewall4`（`fw4.uc`）也没有 `shortcut_fe` 的实现（r4s 的 999-01/100-* 补丁里同样没有），
bootstrap 只有内核侧的 `CONFIG_SHORTCUT_FE`（`953` 补丁）和内核模块。

结论：**这个下拉里只有 无 / 软件 / 硬件 三项是正常现象**，和 r4s 一致。
要让它显示并生效，需要（1）给 luci-base 的 `getFeatures` 加上 `shortcutfe`
（2）给 `fw4.uc` 补 SFE 的 nft 规则，两件事 r4s 都没做。
