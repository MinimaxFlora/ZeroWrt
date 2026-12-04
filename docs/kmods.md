# 内核模块（kmods）源

固件里的 kmod 包必须和**内核版本 + vermagic**完全一致才能加载。官方 `targets` 源只提供
官方内核的 kmod，自己编译的内核（BBRv3 / LRNG / BTF / clang LTO 等补丁）就装不上任何
kmod。所以每次构建都把自己的 kmod 目录发布成一份独立的 apk 源。

链路一共四段：

```
构建  →  kmod-snapshot release  →  openwrt_core 同步  →  kmod.tatalvpai.vip
        (ZeroWrt)                (kmod 分支)            (Pages)
```

## 1. 目录名 = `<内核版本>~<vermagic>-r1`

OpenWrt 的 kernel 包版本由 `package/kernel/linux/Makefile` 决定：

```make
VERSION:=$(LINUX_VERSION)~$(LINUX_VERMAGIC)-r$(LINUX_RELEASE)
```

`LINUX_VERMAGIC` 来自内核树里的 `.vermagic`。`zerowrt/scripts/01-prepare_base-mainline.sh`
在构建前把它固定成：

```bash
grep HASH target/linux/generic/kernel-6.12 \
  | awk -F'HASH-' '{print $2}' | awk '{print $1}' \
  | md5sum | awk '{print $1}' > .vermagic
```

`kernel-defaults.mk` 会把 `$(TOPDIR)/.vermagic` 拷进内核构建目录，于是：

- kernel 包版本 = `6.12.112~<这串 md5>-r1`
- `build.sh` 里的 `kmodpkg_name` 用同一个公式算，两者必然一致

这也是 `default-settings` 能直接读 `grep kernel /etc/apk/world` 拼出源地址的原因。

## 2. 打包与签名

`build.sh` 末尾（`NO_KMOD=y` 时跳过）：

```bash
kmod_hash=$(grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}')
kmodpkg_name="${kernel_version}~${kmod_hash}-r1"

cp -a bin/targets/x86/64/packages "$kmodpkg_name"
rm -f "$kmodpkg_name"/Packages*
for f in bin/packages/x86_64/base/rtl88*a-firmware*.apk; do
    [ -e "$f" ] && cp -a "$f" "$kmodpkg_name"/
done

bash kmod-sign "$kmodpkg_name"
kmod_archive="x86_64-${kernel_version}-${kmod_hash}-r1.tar.gz"
tar zcf "$kmod_archive" "$kmodpkg_name"
```

为什么要重新签索引：往目录里补了 `rtl88xx` 固件包，OpenWrt 生成的 `packages.adb` 已经
过期，必须重建。`kmod-sign` 就是 sbwml 原版脚本，做的事情是：

```bash
apk mkndx --root "$TOP" --keys-dir "$TOP" --allow-untrusted \
    --sign "$TOP/private-key.pem" --output packages.adb *.apk
apk adbdump --format json | "$TOP/scripts/make-index-json.py" -f apk -a "$ARCH_PACKAGES" - > index.json
```

它用的是 **OpenWrt 自己的 apk 工具**，不需要额外的签名程序。

### 密钥

`zerowrt/patch/key.tar.gz` 里装三样东西：

| 文件 | 作用 |
| --- | --- |
| `kmod-sign` | 重建并签名索引的脚本 |
| `private-key.pem` | 签名用私钥（EC P-256） |
| `public-key.pem` | 对应公钥，随固件进 `/etc/apk/keys/` |

`build.sh` 在 clone 完源码后把它解到源码树根目录：

```bash
curl -fsS "$mirror/zerowrt/patch/key.tar.gz" -o key.tar.gz
tar zxf key.tar.gz && rm -f key.tar.gz
```

**这把钥匙和插件源（opkg.tatalvpai.vip）是同一把**，所以：

- 固件里只需要一份 `/etc/apk/keys/public-key.pem`
- `CONFIG_SIGNED_PACKAGES=y` 由 `build.sh` 自动写进 `.config`（前提是解出了 `private-key.pem`）

> 注意：apk 只签**索引**，单个 `.apk` 不带签名。这和 `core.cooluc.com` 的做法一致
> （拿他的包 `apk verify` 同样是 `UNTRUSTED`），客户端信任的是索引，包靠索引里的 hash 校验。

## 3. 发布

`build-release.yml` 的 `Upload kmods to kmod-snapshot` 用 `gh` 直接操作 release：

```bash
# 先删掉 kmod-snapshot 上所有 x86_64-*.tar.gz, 再上传本次的 (--clobber 兜底)
gh release view kmod-snapshot --repo "$GITHUB_REPOSITORY" --json assets --jq '.assets[].name' \
  | grep -E '^x86_64-.*\.tar\.gz$' | xargs -r -n1 gh release delete-asset kmod-snapshot -y
gh release upload kmod-snapshot "$build_dir"/openwrt/x86_64-*.tar.gz --clobber
```

只保留当前内核的那一份归档：每次先删掉 `kmod-snapshot` 里所有 `x86_64-*.tar.gz`，再上传本次的。

**归档名不能带 `~`**：GitHub 上传 release 资产时会把 `~` 改写成 `.`，于是原始文件名和实际资产名
对不上——按名字删不掉、再传同名就报 `already_exists`。所以目录名保持
`<内核版本>~<vermagic>-r1`（要和 kernel 包版本一致），归档名写成
`x86_64-<内核版本>-<vermagic>-r1.tar.gz`。

## 4. 同步与发布站点

`MinimaxFlora/openwrt_core` 的 `openwrt_core.yml`：

```yaml
on:
  workflow_dispatch:
  repository_dispatch:
    types: [sync]
```

流程：下载 `kmod-snapshot` 的 `x86_64-*.tar.gz` → 解到 `25.12/targets/x86/64/` →
逐个检查目录里有 `packages.adb` → `generate_index.py` 生成 Caddy 风格列表页 →
强推 `kmod` 分支。

站点对外地址 **https://kmod.tatalvpai.vip/**：

- 分支内容由 GitHub Pages 提供（Pages 默认域名 `minimaxflora.github.io/openwrt_core`）
- Cloudflare Worker 把 `kmod.tatalvpai.vip/*` 反代到上面那个 Pages 地址

之所以用 Worker：GitHub Pages 无法给 `kmod.tatalvpai.vip` 签发证书（一直卡在
`authorization_created`，换个主机名 30 秒就能签），只能让 Cloudflare 用它的证书做前置。

目录结构：

```
/
├─ 25.12/
│  └─ targets/x86/64/
│     └─ 6.12.112~<vermagic>-r1/
│        ├─ packages.adb        ← 签名索引（apk 读这个）
│        ├─ index.json          ← 给 make-index-json 用
│        └─ *.apk
└─ favicon.ico
```

## 5. 固件如何接入

`default-settings` 的 `zzz-default-settings`：

```sh
sed -i '/targets/d' /etc/apk/repositories.d/distfeeds.list
echo "https://kmod.tatalvpai.vip/25.12/targets/x86/64/$(grep kernel /etc/apk/world | awk -F= '{print $2}')/packages.adb" >> /etc/apk/repositories.d/distfeeds.list

# extra packages
echo "https://opkg.tatalvpai.vip/openwrt-25.12/$(cat /etc/apk/arch)/packages.adb" >> "$distfeeds"
```

`grep kernel /etc/apk/world` 得到的 `6.12.112~<vermagic>-r1` 就是目录名，所以地址一定能对上。

> ⚠️ 这两行是按 **x86/64** 写死的：`default-settings` 只服务 x86_64 固件。如果以后要出
> arm 固件，`sed -i '/targets/d'` 会把官方 targets 源删掉却换成不存在的 x86 路径，
> 必须同时改成 `<target>/<subtarget>` 并让 `build.sh` 产出对应的 kmod 包。

## 6. 验证

```bash
# 索引签名（用插件源那把公钥）
curl -fsSLo /tmp/pub.pem https://opkg.tatalvpai.vip/key-build.pem
mkdir -p /tmp/k && cp /tmp/pub.pem /tmp/k/
curl -fsSLo /tmp/packages.adb "https://kmod.tatalvpai.vip/25.12/targets/x86/64/<dir>/packages.adb"
apk verify --keys-dir /tmp/k /tmp/packages.adb        # -> OK

# 包数量
apk adbdump /tmp/packages.adb | grep -c '^  - name:'

# 目录名是否等于固件里的 kernel 版本
grep '^kernel=' /etc/apk/world
```

## 常见问题

| 现象 | 原因 |
| --- | --- |
| 构建日志 `kmods: skipped` | 没有 `private-key.pem`（key.tar.gz 没下发成功）或 `NO_KMOD=y` |
| `kmod-sign failed` | 目录里没有 `.apk`（没选中 `CONFIG_ALL_KMODS`），或 apk 工具缺失 |
| 站点 404 | 还没跑过 `openwrt_core` 同步，或该内核目录已被新构建替换 |
| `apk add` 说找不到包 | 固件里的 kernel 版本和源目录不一致（换过内核但用了旧固件） |
