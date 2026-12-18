# Package feeds

Third-party packages come from three self-hosted, signed feeds. The builder
sparse-clones each repository's `opkg` branch directory matching the series
and architecture being built (e.g. `openwrt-25.12/x86_64`), imports the
packages into ImageBuilder, and bakes the feed URLs plus the shared signing
public key into the firmware so the package manager (`opkg` on 24.10, `apk`
on 25.12) keeps working after flashing.

| Feed | Repository | Firmware URL |
| --- | --- | --- |
| helloworld | [MinimaxFlora/openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld) | `https://opkg.tatalvpai.vip/openwrt-<series>/<arch>` |
| package | [MinimaxFlora/openwrt_package](https://github.com/MinimaxFlora/openwrt_package) | `https://package.tatalvpai.vip/openwrt-<series>/<arch>` |
| docker | [MinimaxFlora/openwrt_docker](https://github.com/MinimaxFlora/openwrt_docker) | `https://docker.tatalvpai.vip/openwrt-<series>/<arch>` |

Current split of this firmware's third-party set:

- **helloworld**: `luci-app-homeproxy`, `luci-app-nikki` (+ zh-cn i18n)
- **package**: argon theme/config, `autocore-x86`, `luci-app-mosdns`,
  `luci-app-socat`, `luci-app-ramfree`, `luci-app-quickfile`,
  `luci-app-diskman`, `luci-app-adguardhome` (+ zh-cn i18n)
- **docker**: `luci-app-dockerman` (+ zh-cn i18n), `docker`, `dockerd`,
  `containerd`, `runc` — listed explicitly so gh-action-imagebuilder pins
  the feed versions over the official same-name packages
- **official**: base system, LuCI, nginx, ttyd, kernel modules, dnsmasq-full

## Rules

- A missing package is fixed in the feed repository (compile + publish),
  never vendored here.
- Feed domains and the signing key must stay in sync across
  gh-action-imagebuilder, all feeds and this firmware; rotating the key
  means rebuilding/republishing all feeds and then this firmware.
- `autocore-x86` is a `nonshared` package: the package feed's workflow moves
  its artifact into the collected directory. If it disappears from the feed
  index, the manifest assertion here fails — that is intentional.
- Check availability before adding a package:

```bash
curl -s https://package.tatalvpai.vip/openwrt-25.12/x86_64/index.json | grep -o '"luci-app-[a-z-]*"' | sort -u
curl -s https://opkg.tatalvpai.vip/openwrt-25.12/x86_64/index.json | grep -o '"luci-app-[a-z-]*"' | sort -u
```
