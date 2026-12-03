## Packages and feeds

> **Purpose**: answer "how do I install a plugin, why can I not find it, how are feeds configured,
> why does it not run after installing".

### 06.1 Package manager

OpenWrt 25.12 uses **apk** (not opkg). Common commands:

```sh
apk update                       # refresh the indexes
apk search luci-app-             # search
apk add luci-app-openlist2       # install
apk del luci-app-openlist2       # remove
apk info                         # installed list
apk info -L luci-app-ota         # files owned by a package
apk upgrade                      # upgrade installed packages
```

Firmware 24.10 and older use `opkg` with the same semantics (`opkg update`, `opkg install`).

### 06.2 The three sources

Each line of `/etc/apk/repositories.d/distfeeds.list` is one index:

| Feed | Purpose | Default address |
| --- | --- | --- |
| Official feeds (base/luci/packages/routing/telephony/video) | standard OpenWrt packages | a mirror, e.g. `mirrors.cloud.tencent.com/openwrt/...` |
| Plugin feed | extra plugins and tools | `https://opkg.tatalvpai.vip/openwrt-25.12/<arch>/packages.adb` |
| kmods feed | kernel modules bound to the kernel | `https://kmod.tatalvpai.vip/25.12/targets/x86/64/<kernel>/packages.adb` |

The official `targets` line is replaced with the kmods feed on first boot. Adding the `targets` line back
makes kmods mismatch the kernel.

### 06.3 Installing a plugin, end to end

```sh
apk update                       # required, otherwise new packages are invisible
apk search openlist              # confirm the package name
apk add luci-app-openlist2       # install, dependencies come along
/etc/init.d/rpcd restart         # refresh the LuCI menu
```

Reload the browser afterwards; the menu appears only after the front-end cache is refreshed
(Ctrl-F5 if needed).

### 06.4 Common problems

| Symptom | Cause | Fix |
| --- | --- | --- |
| `apk add` says the package does not exist | indexes are stale, or the self-hosted feed is unreachable | `apk update`; test the URL with `curl -I` |
| signature error / UNTRUSTED | the key is missing, or the package was signed by another key | confirm `/etc/apk/keys/public-key.pem` exists; reinstall from the official feed |
| installed but the menu is missing | LuCI cache | remove `/tmp/luci-*` and refresh, or `service rpcd restart` |
| installed but the service will not start | missing dependency or a kernel mismatch | `logread -e <service>`; for kmods see `07-kmods.md` |
| no space left | the overlay is too small | expand it first, see `03-first-boot.md` |
| plugins are gone after a firmware upgrade | the new firmware does not include the old overlay | reinstall them, or keep a package list in the backup |

### 06.5 Back up the package list

```sh
apk info | sort > /etc/config/my-packages.txt
# after a firmware upgrade
while read p; do apk add "$p"; done < /etc/config/my-packages.txt
```

Files under `/etc/config/` are included in the `sysupgrade` backup.

### 06.6 Switch mirror

```sh
sed -i 's,mirrors.cloud.tencent.com,mirrors.ustc.edu.cn,g' /etc/apk/repositories.d/distfeeds.list
apk update
```

Do not change the self-hosted feeds — kmods would stop matching.
