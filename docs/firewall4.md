# Firewall4 enhancement patches

This patch set makes `firewall4` (the nftables frontend) support:

- **fullcone NAT** (nft's `fullcone` expression)
- **BCM fullcone** (Broadcom's `bcm-fullconenat`)
- **flow offload fix**
- **custom nft rules** (raw nft statements can be written in LuCI)

Source: sbwml's **master branch** (25.12 version). The `luci-24.10` patch set in his `linux-6.12` branch
was written for 24.10, and half of it does not apply to `firewall4`/`luci` on 25.12, so the 25.12 version is used here.

## Files

```
zerowrt/patch/firewall4/
  100-openwrt-firewall4-add-custom-nft-command-support.patch   # tree-level -p1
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

## How to apply (in `00-prepare_base.sh`)

| Target | Action |
| --- | --- |
| `package/network/config/firewall4` | 3 patches into `patches/`; source mirror `$(PROJECT_GIT)/project` → `https://github.com/openwrt` |
| Tree root | `100-openwrt-...custom-nft-command-support.patch` via `patch -p1` (it also adds an in-package patch to firewall4, `100-fw4-add-custom-nft-command-support.patch`) |
| `package/libs/libnftnl` | 2 patches into `patches/` |
| `package/network/utils/nftables` | 2 patches into `patches/` |
| `feeds/luci` | 8 patches under `feeds/luci` via `patch -p1` (0008 is our own addition, see below) |

OpenWrt applies the patches one at a time in filename order; `999-02` depends on `999-01` and `nftables/0002` depends on `0001`,
so **do not pick a single patch and apply it alone**.

## Verification record (re-run before changing these patches)

| Target | Version | Result |
| --- | --- | --- |
| `firewall4` | `b6e5157` (`PKG_SOURCE_VERSION` of v25.12.6) | 001 → 999-01 → 999-02 applied cumulatively, **all OK** |
| `libnftnl` | 1.3.1 | 0001 → 0002 **OK** |
| `nftables` | 1.1.6 | 0001 → 0002 **OK** |
| `luci` | `openwrt-25.12` | 0001…0007 **all OK** |
| Tree-root patch 100 | v25.12.6 | `patch -p1` **OK**, embedded in-package patch against `firewall4@b6e5157` **OK** |

Re-check procedure:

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

## Visibility of the LuCI switches

These switches in `luci-app-firewall` are gated by `L.hasSystemFeature()`:

```js
if (L.hasSystemFeature('fullcone')) { ... }
if (L.hasSystemFeature('shortcutfe')) { ... }
if (L.hasSystemFeature('natflow')) { ... }
```

Upstream luci-base's `getFeatures` has none of these keys (only `firewall4 / offloading / ipv6 / zram / mptcp …`),
so these options are hidden by default. This repository does **not** modify `getFeatures` any further (that would change upstream behavior
and would also make the switches appear on firmware with no corresponding module installed); to show them, add the feature in your own luci,
or configure it directly, for example with `uci set firewall.@zone[0].fullcone4=1`.

## Backend packages (cloned together by 00)

| Directory | Source | Package provided |
| --- | --- | --- |
| `package/new/nft-fullcone` | `git.cooluc.com/sbwml/nft-fullcone` | `kmod-nft-fullcone` (nft `fullcone` expression) |
| `package/new/nat6` | `github.com/sbwml/packages_new_nat6` (`openwrt-25.12`) | `nat6` (IPv6 NAT helper) |
| `package/new/natflow` | `github.com/sbwml/package_new_natflow` | `kmod-natflow` |
| `package/new/shortcut-fe` | `git.cooluc.com/sbwml/shortcut-fe` | `kmod-shortcut-fe` / `kmod-fast-classifier` |

`25-config-common` enables `CONFIG_PACKAGE_kmod-nft-fullcone=y` by default;
`natflow` / `shortcut-fe` / `nat6` are not `=y` by default (add them to the config if needed);
their kernel modules are built by `CONFIG_ALL_KMODS=y` but are not installed into the image.

## Kernel-side patches (in `01`, from the linux-6.12 branch of r4s)

```
zerowrt/patch/kernel-6.12/net/
  601-netfilter-export-udp_get_timeouts-function.patch          # required by SFE
  952-net-conntrack-events-support-multiple-registrant.patch    # required by SFE + bcm-fullcone
  953-net-patch-linux-kernel-to-support-shortcut-fe.patch       # SHORTCUT_FE
  982-add-bcm-fullcone-support.patch                            # bcm-fullcone
  983-add-bcm-fullcone-nft_masq-support.patch                   # nft_masq of bcm-fullcone
```

All of them go into `target/linux/generic/hack-6.12/` (applied after backport/pending),
and the following is added to `target/linux/generic/config-6.12`:

```
CONFIG_NF_CONNTRACK_CHAIN_EVENTS=y
CONFIG_SHORTCUT_FE=y
```

**953 has been adapted**: in the original patch the hunk context in `include/linux/skbuff.h` is from 6.18
(`unreadable:1;` is directly followed by `#if defined(CONFIG_NET_SCHED)...`), while in 6.12.112
an extra `__u8 tc_depth:2;` sits in between. The hunk has been rewritten against the real 6.12.112 context (starting line 1010).

Measured (linux-6.12.112 source, applied cumulatively in filename order): all 5 patches **OK**, no `.rej`.

## What is still needed at runtime

The patches only teach `firewall4`/`nftables`/`libnftnl` the `fullcone` statement and make LuCI show the switches.
For them to take effect, the following is also needed:

- **`kmod-nft-fullcone`**: already added (`package/new/nft-fullcone` + default `=y` in config)
- Optional: `kmod-natflow` / `kmod-shortcut-fe` / `kmod-fast-classifier` / `nat6`:
  the packages are cloned in but not installed by default; to use them add `CONFIG_PACKAGE_...=y` in `25-config-common`

> **bcm-fullcone**: kernel side 982/983 is added, but the `libnftnl`/`nftables` patches (added)
> and `CONFIG_NF_CONNTRACK_CHAIN_EVENTS=y` (appended in `01`) are also required.
> **shortcut-fe**: kernel side 601/952/953 is added, the package is in `package/new/shortcut-fe`.

## Shortcut-FE / Natflow in "Traffic offload type"

Both options are shown depending on **whether the module is present** (source `/usr/share/rpcd/ucode/luci`):

```ucode
shortcutfe: access('/sys/module/shortcut_fe/refcnt') == true,
natflow:    access('/dev/natflow_ctl') == true,
```

So they appear as soon as the corresponding module is installed:

| Option | Required package | Our config |
| --- | --- | --- |
| Shortcut-FE | `kmod-shortcut-fe-cm` (depends on `kmod-shortcut-fe`) + `kmod-fast-classifier` | `=y` (both installed into the image) |
| Natflow | `kmod-natflow` | `=m` (built but not installed, same as r4s, so not shown by default) |

The shortcut engine takes over the forwarding path in the `shortcut-fe` module itself; `fw4` does not need to know the `shortcut_fe`
option (fw4 only turns `flow_offloading` off, and once SFE is effective the kernel module handles it).
