<div align="center">

<p align="center">
  <img src="docs/assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 25.12 · GCC 14/15/16 · カーネル BBRv3 + LRNG · OTA 内蔵</b><br>
  GitHub Actions で全自動ビルドされる <b>x86_64</b> ファームウェア。
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/MinimaxFlora/ZeroWrt/openwrt-25.12?color=purple)](https://github.com/MinimaxFlora/ZeroWrt/commits/openwrt-25.12)

[![Kernel](https://img.shields.io/badge/kernel-6.12-informational)](#-カーネルの中身)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%C2%B7%20EFI-informational)](#-ダウンロードとインストール)
[![Toolchain](https://img.shields.io/badge/toolchain-gcc%2014%20%7C%2015%20%7C%2016-informational)](#-自分でビルドする)
[![OTA](https://img.shields.io/badge/OTA-luci--app--ota-brightgreen)](https://github.com/MinimaxFlora/luci-app-ota)

[简体中文](README_zh.md) · [English](README.md) · 日本語 · [한국어](README_ko.md)

[**ダウンロード**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) ·
[**ミラーサイト**](https://ota.tatalvpai.vip/) ·
[**更新インデックス**](https://ota.tatalvpai.vip/ota.json) ·
[**パッケージフィード**](https://opkg.tatalvpai.vip/) ·
[**kmods フィード**](https://kmod.tatalvpai.vip/) ·
[**ドキュメント**](docs/README.md)

</div>

---

## ✨ 特徴

| | |
| --- | --- |
| 🧠 **カーネル** | 6.12 + **BBRv3**（20 個のパッチで直接更新）+ **LRNG**（30 個）+ BTF 修正、すべて既定で有効 |
| ⚙️ **ツールチェーン** | gcc **14 / 15 / 16**、musl。**clang/LLVM** でカーネルをビルドすることも可能（`KERNEL_CLANG_LTO`） |
| 🚀 **ビルド** | GitHub Actions、毎週金曜 18:00 UTC + 手動実行。`BUILD_FAST` でビルド済みツールチェーンを再利用（30〜50 分短縮） |
| 🔄 **OTA** | `luci-app-ota`：確認 → ダウンロード（SHA256 検証）→ `sysupgrade -T` で事前チェック → 設定を保持して更新 |
| 📦 **フィード** | 自前の **opkg** フィードと **kmods** フィード。初回起動時に `distfeeds.list` へ自動登録 |
| 🔐 **署名** | プラグインのインデックス、kmods のインデックス、ファームウェア内蔵の公開鍵はすべて**同じ** EC P-256 鍵 |
| 📚 **ドキュメント** | `docs/` に 10 本。アーキテクチャからトラブルシュートまで、コマンドはそのまま実行可能 |

## 📦 ダウンロードとインストール

1. [**Releases**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) または [**ミラーサイト**](https://ota.tatalvpai.vip/) から最新イメージを取得
2. 検証してからディスク / USB メモリへ書き込み（EFI 起動）:

   ```sh
   sha256sum -c sha256sums.txt                              # 先に検証
   gunzip -c zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz \
     | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

   Windows では balenaEtcher か Rufus（**DD モード**）で解凍後の `.img` を書き込みます。

3. 起動してブラウザで <http://10.0.0.1/> を開く。SSH は `root` / `password`

   > 初回ログイン後すぐに `passwd` でパスワードを変更してください。ビルド時に `root_password` で指定もできます。

4. ディスクがイメージより大きい場合：**システム → DiskMan** でルートパーティションを選び *拡張*、再起動

## 🔄 オンラインアップデート（OTA）

[luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota) を内蔵しているので、USB メモリは不要です：

- LuCI → **システム → OTA Firmware Update**
- `/etc/ota/build.json` と <https://ota.tatalvpai.vip/ota.json> のエントリを比較
- ダウンロード後に SHA256 を検証し、`sysupgrade -T` でイメージを事前チェック
- 既定で設定を保持してインストール

コマンドライン版：

```sh
ota info            # ローカル情報 + 前回の確認結果
ota check           # インデックスを取得して比較（matched_key / newer を確認）
ota download        # バックグラウンドでダウンロード
ota status          # JSON で進捗
ota apply --keep 1  # 書き込み、設定は保持
```

> GitHub からのダウンロードが遅い場合は **OTA → 設定** でアクセラレータを変更できます（既定 `gh-proxy.tatalvpai.vip`）。

<details>
<summary><b>OTA の仕組み</b></summary>

| 生成物 | 生成元 | 用途 |
| --- | --- | --- |
| `/etc/ota/build.json` | `build.sh` → `luci-app-ota/tools/embed_ota_meta.py` | デバイスキー、ターゲット、ビルド時刻 |
| `ota.json`（リリース添付） | [`gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | デバイスごとのエントリ |
| `ota.json`（サイト） | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) | 端末が実際に取得するもの |

ビルドが成功するたびにサイトの `Update OTA index` ワークフローを起動します。端末側は候補キーのうち
**build_date が最新**のものを選びます。詳細は [`docs/ota.md`](docs/ota.md)。

</details>

## 🧩 収録ソフトウェア

| 分野 | 内容 |
| --- | --- |
| プロキシ / ルーティング | PassWall、PassWall2（nftables TProxy）、nikki（mihomo-meta）、sing-box、Xray-core、shadowsocks-rust、SSR-libev、simple-obfs、v2ray-plugin、microsocks、ipt2socks、dns2socks、Haproxy、geoview |
| DNS | mosdns、smartdns、chinadns-ng、v2ray-geoip / geosite — 分割 DNS がすぐ使えます |
| サービス | OpenList2、Lucky、frpc、ZeroTier、WireGuard、Samba4、SQM（CAKE）、DDNS（Cloudflare / GoDaddy / FreeDNS）、USB プリンタ、AirConnect、qBittorrent |
| ストレージ | DiskMan、btrfs / XFS / exFAT / F2FS ツール、parted、smartmontools、zram-swap |
| システム | ttyd（LAN 内はログイン不要）、Argon / Brutal テーマ（既定は Brutal）、nano、yq、coreutils、Docker |
| 更新 | **luci-app-ota** と `ota` コマンド |

主要な LuCI アプリには簡体字中国語の翻訳が含まれています。

## 🛠 自分でビルドする

1. このリポジトリを Fork
2. [`25-config-musl-x86`](zerowrt/25-config-musl-x86)（プラットフォーム）、[`25-config-common`](zerowrt/25-config-common)（パッケージ）、[`zerowrt/scripts/`](zerowrt/scripts) を編集
3. **Actions → Build release → Run workflow**

| 入力 | 意味 |
| --- | --- |
| `device` | `x86_64`（現在の唯一のターゲット） |
| `version` | `release`（最新の v25.12.x タグ）または `snapshot-25.12`（ブランチ追従） |
| `gcc_version` | `14` / `15` / `16` |
| `ccache` | ccache を有効化 |
| `build_options` | 既定 `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y` |
| `lan_addr` / `root_password` | 既定の LAN アドレスと root パスワード |
| `release_tag` | 空なら release は `X86_64`、snapshot は `X86_64-snapshot` |

ビルドが成功するとファームウェアを公開し、`kmod-snapshot` をアップロードし、
[openwrt_core](https://github.com/MinimaxFlora/openwrt_core) と
[Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) を起動します。

ローカルビルド（Linux）：

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

## 🔬 カーネルの中身

<details>
<summary><b>BBRv3 + LRNG + BTF：パッチの当て方</b></summary>

[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) と同じ構成です。パッチはこの
リポジトリに置き、[`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) が
`pushd` + `curl -Os` で `target/linux/generic/` に展開します。適用順はファイル名の番号で決まります。

| パッチ群 | 展開先 | 役割 |
| --- | --- | --- |
| `010-bbr3-0001…0020` | `backport-6.12/` | `net/ipv4/tcp_bbr.c` をその場で **BBRv3** に更新 |
| `011-LRNG-0000…0029` | `hack-6.12/` | **LRNG** 乱数実装。カーネルオプションは `01` が `config-6.12` に書き込み |
| `990-btf-…`、`991-skip-…` | `hack-6.12/` | BTF モジュール警告を抑制、`struct module` のサイズ検査をスキップ |

3 つとも無条件で適用されます。BBRv3 は新しい設定シンボルを追加しません（アルゴリズム名は `bbr` のまま）。
LRNG は `hack/` に置く必要があり（`0026~0029` は OpenWrt 純正の backport を戻すパッチ）、
オプションは `config-6.12` に書きます。`CONFIG_KERNEL_LRNG` を使うとシンボルが重複し、
kconfig が対話的に質問して CI が止まります。

</details>

<details>
<summary><b>clang でカーネルをビルド（KERNEL_CLANG_LTO）</b></summary>

[`generic-25.12/0005`](zerowrt/patch/generic-25.12) が `CONFIG_KERNEL_CC` を追加し、値に `clang` が
含まれるとき `LD="ld.lld" LLVM=1 LLVM_IAS=1` を追加します。`build.sh` は 3 行だけ書き込みます：

```ini
CONFIG_KERNEL_CC="clang"          # ccache 有効なら "ccache clang"
CONFIG_EXTRA_OPTIMIZATION=""      # -falign-functions=32 は gcc 専用
# CONFIG_PACKAGE_kselftests-bpf is not set
```

clang でビルドされる 3 つのパッケージ（`linux-atm`、`macremapper`、`netatop`）にもパッチを当てています
（[`zerowrt/patch/clang/`](zerowrt/patch/clang)）。

> 名前は CLANG_LTO ですが、実際はカーネルを clang/LLVM でビルドするだけで、カーネル LTO は有効にしていません。

</details>

<details>
<summary><b>apk 署名鍵（key.tar.gz）</b></summary>

[`zerowrt/patch/key.tar.gz`](zerowrt/patch/key.tar.gz) には**このプロジェクト自身の** EC P-256 鍵が入っています：

| ファイル | 用途 |
| --- | --- |
| `private-key.pem` | `apk mkndx --sign` で `packages.adb` に署名 |
| `public-key.pem` | `package/base-files` が `/etc/apk/keys/` に配置 |
| `kmod-sign` | kmods のインデックスを再生成して署名 |

`rules.mk` に `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem` が固定されているので、ソースツリー直下に
展開して `CONFIG_SIGNED_PACKAGES` を有効にするだけで済みます。**プラグインフィードと kmods フィードは
同じ鍵を共有します。**

鍵の更新：

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ 公開リポジトリに秘密鍵を置くということは、誰でもあなたのファームウェアが信頼するパッケージに
> 署名できるということです。リポジトリを private にするか、tarball を secret に移してください。

</details>

<details>
<summary><b>ツールチェーンのキャッシュ / gcc 16 / clang で失敗するパッケージ</b></summary>

ビルド済みツールチェーンは [openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches) にあります：

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

`BUILD_FAST=y` のときはまずキャッシュを取得し（タグ `openwrt-25.12`）、30〜50 分短縮します。なければ
通常のツールチェーンビルドに戻ります。URL は `ZEROWRT_TOOLCHAIN_URL` で変更できます。

gcc 16 には [`0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12) が必要です。
`make defconfig` の後、要求したバージョンが本当に選ばれているか検証し、違えば即座に失敗します。

`IGNORE_ERRORS="n m"` により、1 つのパッケージの失敗でビルド全体が止まることはありません。
`xtables-addons`、`coova-chilli`、`rtl8812au-ct`、`rtl8852au`、`rtl8822cs`、`jool` は clang で
スキップされる場合があります（イメージには含まれず、ファームウェア自体は完全です）。

</details>

## 📚 ドキュメント

| ドキュメント | 内容 |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **まずここ（AI / 新人向け）**：構成、ビルドの流れ、厳守事項 |
| [`docs/architecture.md`](docs/architecture.md) | 1 回のビルドで何が起きるか |
| [`docs/build.md`](docs/build.md) | すべてのフラグ / 環境変数、ローカルビルド |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF パッチ、olddefconfig フック、clang カーネル |
| [`docs/ota.md`](docs/ota.md) | インデックスのスキーマ、デバイスキーの照合、OTA の全経路 |
| [`docs/kmods.md`](docs/kmods.md) | 自前 kmods フィード：vermagic、署名、リリース、同期 |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | キャッシュリポジトリ、命名規則、順序 |
| [`docs/release.md`](docs/release.md) | リリース成果物、イメージ名、公開手順 |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 の fullcone / 独自 nft |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | 既知の失敗パターンと結論 |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | コミット規約と 3 つの厳守事項 |
| [`SECURITY.md`](SECURITY.md) | 脆弱性報告と既知のリスク |

## ❓ FAQ

<details><summary><b>EFI とレガシー BIOS のどちら？</b></summary>

両方公開しています。UEFI なら `*-squashfs-combined-efi.img.gz`（推奨）、レガシー BIOS なら
`*-squashfs-combined.img.gz` を選んでください。`ext4-*` 版や rootfs のみのイメージもあります。
</details>

<details><summary><b>ディスクがイメージより大きい</b></summary>

初回起動後に DiskMan で overlay を拡張してください（または `cfdisk` + `resize2fs` / `mkfs.f2fs`）。
</details>

<details><summary><b>OTA が「このデバイス向けのファームウェアがありません」と出る</b></summary>

デバイスキーが一致していません。OTA 画面の *Device key* を確認し、
<https://ota.tatalvpai.vip/ota.json> に存在するか見てください。**OTA → 設定** で手動指定もできます。
</details>

<details><summary><b>別のデバイスを追加したい</b></summary>

`zerowrt/25-config-musl-<device>` を追加し、`build.sh` の `case "$device"` に 1 行、
`SUPPORTED_BOARDS` にデバイス名、`.github/workflows/build-release.yml` の `device` に選択肢を追加します。
</details>

## 🙏 謝辞

以下はこのビルドが実際に取得しているプロジェクトです（`zerowrt/scripts/*` の `git clone` と
パッチの出所を集計したもの）。

| プロジェクト | ここでの役割 |
| --- | --- |
| [openwrt/openwrt](https://github.com/openwrt/openwrt) + `luci` / `packages` / `routing` / `telephony` / `video` | ベースツリー全体と上流パッケージ |
| [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) | スクリプト構成、パッチ管理、kmods のパッケージング、`key.tar.gz` の方式 |
| [sbwml](https://github.com/sbwml)（40 以上のリポジトリ） | PassWall 一式（`openwrt_helloworld`）、mosdns、openlist2、diskman、dockerman、golang/rust、各種ドライバ、autocore |
| [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) | BBRv3 / LRNG パッチ（6.12 系） |
| [Openwrt-Passwall/openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall) | PassWall / PassWall2 |
| [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | nikki（mihomo-meta） |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon テーマ |
| [eamonxg](https://github.com/eamonxg) | aurora / shadcn テーマと設定アプリ |
| [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky) | Lucky |
| [kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf) | vmlinux BTF |
| [anothaDev](https://github.com/anothaDev) · [itsmaiGe](https://github.com/itsmaiGe) · [NXN-MAX](https://github.com/NXN-MAX) · [zzsj0928](https://github.com/zzsj0928) · [mrjoechen](https://github.com/mrjoechen) | その他の LuCI テーマ（vantage / 7dollar / Athena / liquid / carbon） |
| [UnblockNeteaseMusic](https://github.com/UnblockNeteaseMusic) · [timsaya](https://github.com/timsaya) | NetEase 制限解除、Bandix |

| [OpenWrt](https://github.com/openwrt/openwrt) | [sbwml](https://github.com/sbwml/r4s_build_script) | [QiuSimons](https://github.com/QiuSimons/YAOF) | [PassWall](https://github.com/Openwrt-Passwall/openwrt-passwall) |
| :-------------: | :-------------: | :-------------: | :-------------: |
| <img width="100" src="https://avatars.githubusercontent.com/u/2528830?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/16485166?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/45143996?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/253070042?v=4"/> |
| [nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | [Argon](https://github.com/jerrykuku/luci-theme-argon) | [aurora](https://github.com/eamonxg/luci-theme-aurora) | [Lucky](https://github.com/gdy666/luci-app-lucky) |
| <img width="100" src="https://avatars.githubusercontent.com/u/198439251?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/9485680?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/114069097?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/2849711?v=4"/> |

## 📄 ライセンス

各コンポーネントのライセンスは上流に準じます。このリポジトリのスクリプトは現状のまま提供され、
いかなる保証もありません。書き込みには常にリスクが伴います。
