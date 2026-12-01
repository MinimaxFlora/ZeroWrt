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
| `feeds/luci` | 7 个补丁在 `feeds/luci` 下 `patch -p1` |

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

## 运行时还需要什么

补丁只让 `firewall4`/`nftables`/`libnftnl` 认识 `fullcone` 语句、让 LuCI 露出开关。
要真的生效还需要：

- **`kmod-nft-fullcone`** — 内核模块（sbwml 的 `nft-fullcone` 仓库），没有它
  `nft add rule ... fullcone` 会报错
- 可选：`nat6`（IPv6 NAT 辅助）、`natflow`、`shortcut-fe` 对应 LuCI 选项的后端

这些包目前**没有**加进本仓库，需要的话再补（各自都是独立的 feed 克隆）。
