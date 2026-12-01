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
    0008-luci-base-getFeatures-expose-fullcone.patch        # 本仓库自己加的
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

## 为什么需要 0008（自己加的）

`luci-app-firewall` 的这些开关是用 `L.hasSystemFeature()` 门控的：

```js
if (L.hasSystemFeature('fullcone')) { ... }
if (L.hasSystemFeature('shortcutfe')) { ... }
if (L.hasSystemFeature('natflow')) { ... }
if (L.hasSystemFeature('offload_hw')) { ... }
```

但 **上游 luci-base 的 `getFeatures`（`modules/luci-base/root/usr/share/rpcd/ucode/luci`）
里根本没有这几个键**，只有 `firewall4 / offloading / ipv6 / zram / mptcp …`。
所以只打 sbwml 的那 7 个 LuCI 补丁，选项永远是隐藏的——他的构建也一样。

因此补丁 `0008-luci-base-getFeatures-expose-fullcone.patch` 往 features 字典里加了：

```ucode
fullcone:   access('/sys/module/nft_fullcone'),
shortcutfe: access('/sys/module/shortcut_fe'),
natflow:    access('/sys/module/natflow'),
offload_hw: false,     // x86 没有硬件 offload
```

模块存在（`kmod-nft-fullcone` 默认装进固件）时，LuCI 的 "Full Cone NAT" 下拉才会出现。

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

## 运行时还需要什么

补丁只让 `firewall4`/`nftables`/`libnftnl` 认识 `fullcone` 语句、让 LuCI 露出开关。
要真的生效还需要：

- **`kmod-nft-fullcone`** — 已加（`package/new/nft-fullcone` + config 默认 `=y`）
- 可选：`kmod-natflow` / `kmod-shortcut-fe` / `kmod-fast-classifier` / `nat6` —
  包已经 clone 进来，但默认没装；要用就在 `25-config-common` 里加 `CONFIG_PACKAGE_...=y`

> **bcm-fullcone**（Broadcom 方案）还需要内核侧补丁（sbwml 的 `kernel-6.18/net/982,983`），
> 本项目只加了 firewall4/libnftnl/nftables 的用户态支持。x86 上一般用 nft-fullcone 就够。
