<div align="center">

<p align="center">
  <img src="assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 24.10 + 25.12 · x86-64 + rockchip · nginx + Argon · 署名パッケージフィード</b><br>
  公式 ImageBuilder から GitHub Actions で完全自動ビルドされる <b>ZeroWrt</b> ファームウェア。
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml)
[![QC](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/qc.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/qc.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[![OpenWrt](https://img.shields.io/badge/OpenWrt-24.10%20%2B%2025.12-00A98F?logo=openwrt&logoColor=white)](#)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%2B%20rockchip-informational)](#)
[![Builder](https://img.shields.io/badge/builder-ImageBuilder-informational)](https://github.com/MinimaxFlora/gh-action-imagebuilder)
[![Feeds](https://img.shields.io/badge/feeds-signed-brightgreen)](https://package.tatalvpai.vip/)

[简体中文](README_zh.md) · [繁體中文](README_zh_TW.md) · [English](README.md) · 日本語 · [한국어](README_ko.md)

[**ダウンロード**](https://github.com/MinimaxFlora/ZeroWrt/releases) · [**ビルド**](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml) · [**package フィード**](https://package.tatalvpai.vip/) · [**helloworld フィード**](https://opkg.tatalvpai.vip/) · [**ドキュメント**](docs/README.md)

</div>

---

**ZeroWrt** は **ZeroWrt** ファームウェアをビルドします。x86-64 と rockchip（NanoPi R2S/R4S/R5S、R76S は 25.12 のみ）向けのそのまま書き込める OpenWrt イメージで、公式 ImageBuilder を使って GitHub Actions 上で全自動で生成されます。リリースタグはベースの OpenWrt バージョンと対応します（`v25.12.6` は OpenWrt 25.12.6）。

## ✨ ハイライト

|  |  |
| --- | --- |
| 🔄 **バージョン自動検出** | ワークフローが毎日 OpenWrt 24.10.x と 25.12.x の最新版を検出し、新版があるときだけビルドします |
| 📦 **公式 ImageBuilder** | [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) で公式 tarball から sha256 検証付きでビルド。Docker 不要、フルソースビルド不要 |
| 🌐 **署名付きフィード** | サードパーティパッケージは署名付き [openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld) と [openwrt_package](https://github.com/MinimaxFlora/openwrt_package) から取得し、共有署名鍵は組み込み済み |
| 🧾 **内容を検証** | `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` のパッケージが manifest に無ければビルドは失敗します |
| 🏷️ **追跡可能なリリース** | タグとリリースは OpenWrt バージョン名で、SHA256 とパッケージ manifest を添付 |

## ⬇️ ダウンロードと書き込み

[Releases](https://github.com/MinimaxFlora/ZeroWrt/releases) から最新イメージを取得し、`sha256sums.txt` で検証してから、お使いのデバイス向けイメージを書き込んでください（x86-64：`*-squashfs-combined.img.gz`（BIOS）または `*-squashfs-combined-efi.img.gz`（UEFI）、NanoPi：ボードに対応する `rockchip-armv8-friendlyarm_nanopi-*` イメージ。R76S は 25.12 のみ）。

## ⚙️ デフォルト設定

|  |  |
| --- | --- |
| 管理アドレス | `10.0.0.1` |
| ユーザー名 / パスワード | `root` / `password` — **初回ログイン後すぐに変更してください** |
| Web サーバー / テーマ | nginx + LuCI、Argon テーマ |
| Rootfs サイズ | 1024 MB |
| ターゲット | x86-64（generic）、rockchip-armv8（NanoPi R2S/R4S/R5S、R76S は 25.12 のみ） |

## 📦 同梱パッケージ

完全なリストは [`config/24-config-common`](config/24-config-common) / [`config/25-config-common`](config/25-config-common) + 対応する `config/<24|25>-config-musl-<x86_64|rockchip>` にあり、毎回のビルドで manifest と照合されます：

- `dnsmasq-full`
- `luci-compat`
- `ip-full`
- `kmod-tun`
- `kmod-inet-diag`
- `kmod-nft-tproxy`
- `kmod-nft-socket`
- `luci-app-ttyd`
- `luci-i18n-ttyd-zh-cn`
- `luci-i18n-base-zh-cn`
- `luci-i18n-firewall-zh-cn`
- `openssh-sftp-server`
- `apk-openssl`
- `libustream-openssl`
- `luci-i18n-package-manager-zh-cn`
- `luci-nginx`
- `luci-theme-argon`
- `luci-app-argon-config`
- `luci-i18n-argon-config-zh-cn`
- `autocore-x86` (x86-64 のみ)
- `autocore-arm` (rockchip のみ)
- `luci-app-homeproxy`
- `luci-app-nikki`
- `luci-app-mosdns`
- `luci-app-socat`
- `luci-app-ramfree`
- `luci-app-quickfile`
- `luci-app-diskman`
- `luci-app-adguardhome`
- `luci-app-nlbwmon`
- `luci-app-ddns`
- `luci-app-natmap`
- `luci-app-samba4`
- `luci-app-upnp`
- `luci-app-watchcat`
- `luci-app-wol`
- `luci-app-frpc`
- `luci-app-eqos`
- `luci-app-netspeedtest`
- `speedtest-cli`
- `luci-app-daeuniverse`
- `vmlinux-btf`
- `luci-app-airconnect`
- `zram-swap`
- `ethtool`
- `kmod-fs-f2fs`
- `luci-proto-wireguard`
- `qrencode`
- `kmod-usb-net-rndis`
- `kmod-usb-net-ipheth`
- `usbmuxd`
- `kmod-usb-net-cdc-ether`
- `kmod-tcp-bbr`（rockchip のみ、x86-64 は BBRv3）
- `kmod-tcp-bbr3` (x86-64 のみ)
- `luci-app-commands`
- `ddns-scripts`
- `ddns-scripts-services`
- `ddns-scripts-cloudflare`
- `ddns-scripts-dnspod`
- `ddns-scripts-aliyun` (25.12 のみ)
- `luci-i18n-homeproxy-zh-cn`
- `luci-i18n-nikki-zh-cn`
- `luci-i18n-mosdns-zh-cn`
- `luci-i18n-socat-zh-cn`
- `luci-i18n-ramfree-zh-cn`
- `luci-i18n-quickfile-zh-cn`
- `luci-i18n-diskman-zh-cn`
- `luci-i18n-adguardhome-zh-cn`
- `luci-i18n-nlbwmon-zh-cn`
- `luci-i18n-ddns-zh-cn`
- `luci-i18n-natmap-zh-cn`
- `luci-i18n-samba4-zh-cn`
- `luci-i18n-upnp-zh-cn`
- `luci-i18n-watchcat-zh-cn`
- `luci-i18n-wol-zh-cn`
- `luci-i18n-frpc-zh-cn`
- `luci-i18n-eqos-zh-cn`
- `luci-i18n-netspeedtest-zh-cn`
- `luci-i18n-commands-zh-cn`
- `kmod-igc` (x86-64 のみ)
- `kmod-igb` (x86-64 のみ)
- `kmod-e1000e` (x86-64 のみ)
- `kmod-i40e` (x86-64 のみ)
- `kmod-iavf` (x86-64 のみ)
- `kmod-ixgbe` (x86-64 のみ)
- `kmod-ixgbevf` (x86-64 のみ)
- `kmod-r8169` (x86-64 のみ)
- `kmod-r8125` (x86-64 のみ)
- `kmod-usb-net-rtl8152` (x86-64 のみ)
- `r8152-firmware` (x86-64 のみ)
- `kmod-mlx4-core` (x86-64 のみ)
- `kmod-mlx5-core` (x86-64 のみ)
- `kmod-vmxnet3` (x86-64 のみ)
- `kmod-drm-i915` (x86-64 のみ)
- `i915-firmware-dmc` (x86-64 のみ)
- `kmod-hwmon-pwmfan` (rockchip のみ)

## 🔨 自分でビルド

リポジトリを fork して **Actions → Build ZeroWrt firmware → Run workflow** を実行してください。手動実行では現行版を常に再ビルドして再公開します。既存の同バージョンの release と tag は自動で削除され、再作成されます。パッケージ変更は `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` を編集します（各パッケージは、それを含む設定に対応する系列とアーキテクチャの公式フィードか署名付きフィードに存在する必要があります）。

## 🧩 仕組み

1. `scripts/detect-version.sh` が downloads.openwrt.org から最新 24.10.x と 25.12.x を解決します。
2. スケジュールと push の実行では、release `v<バージョン>` が既にあるバージョンをスキップします。手動実行では常に再ビルドして再公開します。
3. [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder) がパッケージリスト、LAN IP `10.0.0.1`、デフォルトパスワード（ハッシュのみ埋め込み）でビルドします。
4. `scripts/assert-manifest.sh` が全パッケージの存在を検証します。
5. イメージを `zerowrt-<バージョン>-…` に改名し、チェックサム付きで tag + release `v<バージョン>` として公開します。

## 📚 ドキュメント

Agent/コントリビューター向けドキュメントは [`docs/`](docs/README.md) にあります——まず [`docs/ai-quickstart.md`](docs/ai-quickstart.md) を読んでください。

## ❓ よくある質問

**新しいリリースが無いのはなぜ？**

上流がどちらの系列でも新しいポイントリリースをまだ出していないため、毎日のチェックはスキップされます。

**IP やパスワードは変更できますか？**

fork の `.github/workflows/build.yml` の `lan_ip` / `root_password` を編集するか、書き込み後にルーターで変更してください。

**パッケージの入手先は？**

公式 OpenWrt フィードと自前の署名付きフィード2つです。ドメインと署名鍵はファームウェアに組み込まれ、書き込み後もパッケージマネージャ（24.10 は `opkg`、25.12 は `apk`）が使えます。

## 🙏 謝辞

[OpenWrt](https://openwrt.org)、[gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder)、上記フィードの上に構築されています。上流の作者の皆様に感謝します。

## 📄 ライセンス

[MIT](LICENSE)
