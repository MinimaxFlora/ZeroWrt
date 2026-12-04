<div align="center">

<p align="center">
  <img src="docs/assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 25.12 · GCC 14/15/16 · BBRv3 + LRNG 核心 · 內建 OTA</b><br>
  基於 OpenWrt 25.12 原始碼、由 GitHub Actions 全自動編譯的 <b>x86_64</b> 韌體，內建線上更新。
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/MinimaxFlora/ZeroWrt/openwrt-25.12?color=purple)](https://github.com/MinimaxFlora/ZeroWrt/commits/openwrt-25.12)

[![Kernel](https://img.shields.io/badge/kernel-6.12-informational)](#-深入核心)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%C2%B7%20EFI-informational)](#-下載與安裝)
[![Toolchain](https://img.shields.io/badge/toolchain-gcc%2014%20%7C%2015%20%7C%2016-informational)](#-自己編譯)
[![OTA](https://img.shields.io/badge/OTA-luci--app--ota-brightgreen)](https://github.com/MinimaxFlora/luci-app-ota)

[简体中文](README_zh.md) · 繁體中文 · [English](README.md) · [日本語](README_ja.md) · [한국어](README_ko.md)

[**下載韌體**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) ·
[**下載站**](https://ota.tatalvpai.vip/) ·
[**更新索引**](https://ota.tatalvpai.vip/ota.json) ·
[**外掛來源**](https://opkg.tatalvpai.vip/) ·
[**kmods 來源**](https://kmod.tatalvpai.vip/) ·
[**說明文件**](docs/README.md)

</div>

---

## ✨ 亮點

| | |
| --- | --- |
| 🧠 **核心** | 6.12 + **BBRv3**（20 個補丁原地升級）+ **LRNG**（30 個補丁）+ BTF 修正，預設全部啟用 |
| ⚙️ **工具鏈** | gcc **14 / 15 / 16** 任選，musl；可選 **clang/LLVM** 編譯核心（`KERNEL_CLANG_LTO`） |
| 🚀 **建置** | GitHub Actions 每週五排程 + 手動觸發；`BUILD_FAST` 命中預編譯工具鏈可省 30~50 分鐘 |
| 🔄 **OTA** | 內建 `luci-app-ota`：檢查 → 下載（SHA256 強制驗證）→ `sysupgrade -T` 預檢 → 保留設定更新 |
| 📦 **軟體來源** | 自建 **opkg 外掛來源** 與 **kmods 來源**，韌體首次開機自動寫入 `distfeeds.list` |
| 🔐 **簽章** | 外掛索引、kmods 索引、韌體內建公鑰使用**同一把** EC P-256 金鑰 |
| 📚 **文件** | `docs/` 下 10 篇，從架構到踩坑紀錄，指令可直接複製 |

## 📦 下載與安裝

1. 到 [**Releases**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) 或 [**下載站**](https://ota.tatalvpai.vip/) 取得最新映像檔
2. 驗證後寫入硬碟 / USB 隨身碟（EFI 開機）：

   ```sh
   sha256sum -c sha256sums.txt                              # 先驗證
   gunzip -c zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz \
     | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

   Windows 下用 balenaEtcher 或 Rufus（**DD 模式**）寫入解壓後的 `.img`。

3. 開機後用瀏覽器開啟 <http://10.0.0.1/>，SSH 帳號 `root` / `password`

   > 首次登入後請立刻改密碼（`passwd`），或在編譯時用 `root_password` 參數指定。

4. 磁碟比映像檔大時擴容：**系統 → DiskMan** 選根分割區 *擴容*（或 `cfdisk` + `resize2fs`），重新開機生效

## 🔄 線上更新（OTA）

韌體內建 [luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota)，裝好之後不需要 USB 隨身碟：

- LuCI → **系統 → OTA Firmware Update**
- 讀 `/etc/ota/build.json` 的建置時間，與 <https://ota.tatalvpai.vip/ota.json> 裡的項目比對
- 下載完強制驗證 SHA256，並用 `sysupgrade -T` 預檢，不合格直接丟棄
- 安裝預設保留設定

命令列等效操作：

```sh
ota info            # 本機資訊 + 上次檢查結果
ota check           # 取得索引並比對（看 matched_key / newer）
ota download        # 背景下載
ota status          # JSON 進度
ota apply --keep 1  # 安裝並保留設定
```

> GitHub 下載慢？在 **線上更新 → 設定** 裡換加速站，預設 `gh-proxy.tatalvpai.vip`。

<details>
<summary><b>OTA 是怎麼串起來的</b></summary>

| 產物 | 由誰產生 | 作用 |
| --- | --- | --- |
| `/etc/ota/build.json` | `build.sh` 呼叫 `luci-app-ota/tools/embed_ota_meta.py` | 裝置 key、目標平台、建置時間 |
| `ota.json`（Release 附件） | [`gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | 合併本裝置項目 |
| `ota.json`（站台） | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) | 裝置實際取得的那份 |

每次建置成功會自動 `repository_dispatch` 觸發站台的 `Update OTA index` 工作流程。
裝置端會在所有候選 key 中取 **build_date 最新** 的項目，詳見 [`docs/ota.md`](docs/ota.md)。

</details>

## 🧩 內建軟體

| 分類 | 內容 |
| --- | --- |
| 代理 / 分流 | PassWall、PassWall2（nftables TProxy）、nikki（mihomo-meta）、sing-box、Xray-core、shadowsocks-rust、SSR-libev、simple-obfs、v2ray-plugin、microsocks、ipt2socks、dns2socks、Haproxy、geoview |
| DNS | mosdns、smartdns、chinadns-ng、v2ray-geoip / geosite，分流開箱可用 |
| 服務 | OpenList2、Lucky、frpc、ZeroTier、WireGuard、Samba4、SQM（CAKE）、DDNS（Cloudflare / GoDaddy / FreeDNS）、USB 印表機、AirConnect、qBittorrent、jool（NAT64 / SIIT） |
| 儲存 | DiskMan、btrfs / XFS / exFAT / F2FS 工具、parted、smartmontools、zram-swap |
| 系統 | ttyd（區域網路免登入）、Argon 與 Brutal 主題（預設 Brutal）、nano、yq、coreutils、Docker |
| 更新 | **luci-app-ota** + 命令列 `ota` |

主介面均已編譯中文語言包。

## 🛠 自己編譯

1. Fork 本儲存庫
2. 改設定：[`25-config-musl-x86`](zerowrt/25-config-musl-x86)（平台）、[`25-config-common`](zerowrt/25-config-common)（套件）或 [`zerowrt/scripts/`](zerowrt/scripts)
3. **Actions → Build release → Run workflow**

| 參數 | 說明 |
| --- | --- |
| `device` | 裝置，目前只有 `x86_64` |
| `version` | `release`（最新 v25.12.x tag）或 `snapshot-25.12`（跟分支） |
| `gcc_version` | `14` / `15` / `16` |
| `ccache` | 是否啟用 ccache |
| `build_options` | 預設 `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y` |
| `lan_addr` / `root_password` | 預設 LAN 位址與 root 密碼 |
| `release_tag` | 留空則 release→`X86_64`、snapshot→`X86_64-snapshot` |

建置成功後自動：發佈韌體 → 發佈 `kmod-snapshot` → 觸發 [openwrt_core](https://github.com/MinimaxFlora/openwrt_core) 與 [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website)。

本機編譯（Linux）：

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

## 🔬 深入核心

<details>
<summary><b>BBRv3 + LRNG + BTF：補丁怎麼落地</b></summary>

串接方式對齊 [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)：補丁放在儲存庫裡，
由 [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) 用 `pushd` + `curl -Os`
逐一放到 `target/linux/generic/`，檔名前綴決定套用順序。

| 補丁 | 落地位置 | 作用 |
| --- | --- | --- |
| `010-bbr3-0001…0020` | `backport-6.12/` | 原地把 `net/ipv4/tcp_bbr.c` 升級成 **BBRv3** |
| `011-LRNG-0000…0029` | `hack-6.12/` | **LRNG** 亂數實作；核心選項由 `01` 寫進 `config-6.12` |
| `990-btf-…`、`991-skip-…` | `hack-6.12/` | 關掉 BTF 模組警告、跳過 `struct module` 尺寸檢查 |

三組**預設無條件套用**。BBRv3 不新增設定符號（演算法名稱仍是 `bbr`）；LRNG 必須放 `hack/`
（`0026~0029` 是回退 OpenWrt 自帶 backport 的補丁），且選項要寫進 `config-6.12`——
寫成 `CONFIG_KERNEL_LRNG` 會產生重複符號，讓 kconfig 進入互動提問，CI 直接卡死。

</details>

<details>
<summary><b>用 clang 編譯核心（KERNEL_CLANG_LTO）</b></summary>

[`generic-25.12/0005`](zerowrt/patch/generic-25.12) 新增 `CONFIG_KERNEL_CC`，並在值含 `clang` 時給
`KERNEL_MAKE_FLAGS` 追加 `LD="ld.lld" LLVM=1 LLVM_IAS=1`。`build.sh` 只寫三行：

```ini
CONFIG_KERNEL_CC="clang"          # 開 ccache 則為 "ccache clang"
CONFIG_EXTRA_OPTIMIZATION=""      # -falign-functions=32 是 gcc 專用
# CONFIG_PACKAGE_kselftests-bpf is not set
```

順帶修三個會被 clang 編到的套件：`linux-atm`、`macremapper`、`netatop`（補丁在
[`zerowrt/patch/clang/`](zerowrt/patch/clang)）。

> 名字叫 CLANG_LTO，實際是**用 clang 編譯核心**，並沒有開啟核心 LTO。

</details>

<details>
<summary><b>apk 簽章金鑰（key.tar.gz）</b></summary>

[`zerowrt/patch/key.tar.gz`](zerowrt/patch/key.tar.gz) 裡是**本專案自己的** EC P-256 金鑰：

| 檔案 | 用途 |
| --- | --- |
| `private-key.pem` | `apk mkndx --sign` 為 `packages.adb` 簽章 |
| `public-key.pem` | 由 `package/base-files` 裝進韌體的 `/etc/apk/keys/` |
| `kmod-sign` | 重新打包 kmod 時重建並簽章索引 |

`rules.mk` 裡寫死 `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem`，所以 `build.sh` 只要把它解到原始碼樹
根目錄，`CONFIG_SIGNED_PACKAGES` 就會用你的私鑰簽章。**外掛來源與 kmods 來源用的是同一把金鑰。**

換金鑰：

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ 私鑰放在儲存庫裡 = 拿到它的人就能簽出你的韌體會信任的套件。建議儲存庫保持 private，或改用 secret。

</details>

<details>
<summary><b>工具鏈快取 / gcc 16 / 已知編不過的套件</b></summary>

工具鏈預編譯在 [openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches)：

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

`BUILD_FAST=y` 時先嘗試下載（tag `openwrt-25.12`），命中可省 30~50 分鐘；沒命中退回完整編譯，
不會失敗。換位址用 `ZEROWRT_TOOLCHAIN_URL`。

gcc 16 需要 [`0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12)，
`build.sh` 在 `make defconfig` 後會驗證 `.config` 真的選中要求的版本，選不上立即報錯。

`IGNORE_ERRORS="n m"` 讓個別套件失敗不中斷建置；`xtables-addons`、`coova-chilli`、`rtl8812au-ct`、
`rtl8852au`、`rtl8822cs` 等在 clang 下可能被跳過（不在映像檔裡，不影響韌體完整性）。

</details>

## 📚 說明文件

| 文件 | 內容 |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **給 AI / 新手**：5 分鐘摸清結構、建置流程與硬性限制 |
| [`docs/architecture.md`](docs/architecture.md) | 一次建置到底發生什麼事 |
| [`docs/build.md`](docs/build.md) | 所有參數 / 環境變數 / 本機建置 |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF、olddefconfig hook、clang 核心 |
| [`docs/ota.md`](docs/ota.md) | 索引結構、裝置鍵比對、OTA 全鏈路 |
| [`docs/kmods.md`](docs/kmods.md) | 自建 kmods 來源：vermagic、簽章、發佈、同步 |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | 快取儲存庫、命名規則、順序 |
| [`docs/release.md`](docs/release.md) | 產物清單、映像檔命名、發佈流程 |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 增強（fullcone / 自訂 nft） |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | 已知失敗模式與結論 |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | 提交規範與三條硬規則 |
| [`SECURITY.md`](SECURITY.md) | 漏洞回報 + 已知風險 |

## 🤖 智能體技能

`skills/` 下有兩個技能，都是純 Markdown、零依賴。用 [`skills`](https://github.com/vercel-labs/skills)
CLI 一行指令安裝，**不需要複製整個倉庫**：

```sh
npx skills add MinimaxFlora/ZeroWrt -g                                  # 先列出再選
npx skills add MinimaxFlora/ZeroWrt --skill zerowrt-user-guide -a claude-code
npx skills add MinimaxFlora/ZeroWrt --skill flash-firmware -a codex
```

| 技能 | 負責 | 入口 |
| --- | --- | --- |
| **zerowrt-user-guide** | 安裝、首次設定、LuCI、OTA、套件、kmod、網路、排錯 | [`SKILL.md`](skills/zerowrt-user-guide/SKILL.md) |
| **flash-firmware** | 寫 USB/磁碟、OTA 刷寫、刷完自檢 | [`SKILL.md`](skills/flash-firmware/SKILL.md) |

想手動複製也行：`git sparse-checkout set skills` 後 `cp -r skills/* ~/.claude/skills/`。
刷寫技能預設安全：先 `--dry-run`、自動驗證 sha256、寫入磁碟必須加 `--yes`。

## ❓ 常見問題

<details><summary><b>用 EFI 還是傳統 BIOS？該下哪個檔案？</b></summary>

兩種開機都會發佈，看檔名就能選對：

| 開機方式 | 檔案 | 說明 |
| --- | --- | --- |
| UEFI | `zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz` | 推薦，磁碟需為 GPT/ESP 配置 |
| 傳統 BIOS | `zerowrt-25.12.6-x86-64-generic-squashfs-combined.img.gz` | 老機器，開啟 CSM/Legacy |

怎麼判斷：BIOS 設定裡有 UEFI、磁碟是 GPT，就用帶 `-efi` 的；只有 Legacy/CSM 選項，就用一般的
`combined`。已經在跑 Linux 的話：`[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`。

另外兩個維度：

* **squashfs 與 ext4** —— `squashfs` 根檔案系統唯讀，變更進 overlay：可以一鍵回覆出廠
  （`firstboot`），是推薦預設。`ext4` 直接寫根分割區（不能回覆出廠，改起來直觀，但寫壞了就麻煩）。
* **combined 與 rootfs / kernel.bin** —— `combined` 含引導 + 核心 + 根檔案系統，可以直接 dd/Etcher。
  `rootfs`、`kernel.bin` 是給 PVE / ESXi / 自己寫 GRUB 的場景用的。

選錯開機方式不會損壞裝置，只是起不來，換另一個檔案重刷即可。
</details>

<details><summary><b>磁碟比映像檔大，剩下的空間怎麼用？</b></summary>

映像檔按原樣寫入，256G 的碟刷完還是只有原來那麼點空間。兩種辦法：

1. **圖形介面** —— 系統 → DiskMan，選中根分割區（squashfs 映像是 `/dev/sda2`），按 *擴容*，確認，重新開機。
   分割區和檔案系統一次搞定。
2. **命令列** ——

   ```sh
   lsblk                  # 找根分割區，通常是 /dev/sda2
   cfdisk /dev/sda        # 把 sda2 拉到滿，寫入，離開
   resize2fs /dev/sda2    # ext4；f2fs 用 `mount -o remount,resize /dev/sda2`
   df -h /
   ```

   squashfs 映像裡可寫的是 **overlay**：先擴分割區，再擴 overlay 的檔案系統（DiskMan 會一起做）。

只是跑幾個容器、用不了幾個 G 的話可以不動，overlay 會按需佔用剩餘空間。
</details>

<details><summary><b>OTA 提示「索引中沒有適用於此裝置的韌體」</b></summary>

索引是「裝置鍵 → 映像檔」的對應，機器上報的鍵不在清單裡就會這樣。

鍵從哪來：`/etc/ota/build.json` 裡的 `device`（例如 `x86_64`）加上開機變體，所以 x86 的鍵是
`x86_64+efi` / `x86_64+bios`；路由器類裝置用 profile 名稱（如 `ruijie_rg-x60-new`）。
客戶端會拼一串候選鍵（`x86_64+efi`、`x86_64`、`<board_name>+efi`、`generic+efi`…），
取 **build_date 最新** 的那筆。沒有候選鍵就是「沒有韌體」。

排查：

1. 開啟 **系統 → OTA Firmware Update**，記下頁面顯示的 *Device key*
2. 到 <https://ota.tatalvpai.vip/ota.json> 裡搜這個鍵
3. 找不到？要嘛等——每次建置完成後幾分鐘索引會自動刷新；要嘛在 **OTA → 設定 → Device** 手動指定
4. 建置完好幾個小時還沒有？去看 [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website/actions)
   的同步任務是不是失敗了

命令列等效：`uci set ota.@ota[0].device='x86_64'; uci commit ota`，然後按 *重試*。
</details>

<details><summary><b>想加一台新裝置 / 新平台怎麼做？</b></summary>

目前只接了 `x86_64`，但零件都是通用的：

1. **平台設定** —— 複製 `zerowrt/25-config-musl-x86` 為 `zerowrt/25-config-musl-<裝置>`，改
   `CONFIG_TARGET_*`（target / subtarget / device）和映像檔類型
2. **build.sh** —— 加一個 `case` 分支設定 `target_dir`（`<target>/<subtarget>`）和 profile 名稱，
   並把裝置名加進 `SUPPORTED_BOARDS`
3. **工作流程** —— 在 `.github/workflows/build-release.yml` 的 `device` 選項裡加一項
4. **OTA** —— 確認 `embed_ota_meta.py` 寫出的 `device` / `target` 正確；kmods 打包步驟和
   `default-settings` 裡的來源位址現在寫死 `x86/64`（`25.12/targets/x86/64`），要改成對應的
   `<target>/<subtarget>` 並重新產生 kmods 套件

除此之外（OTA 索引、kmods 發佈、站台產生）都只認建置產出的 target，不用改。
</details>

<details><summary><b>更新時怎麼保留設定？</b></summary>

OTA 預設保留（`ota apply --keep 1`，或頁面上的「保留設定」開關）。要清空就用 `ota apply --keep 0`，
等於 `sysupgrade -n`。

手動刷：`sysupgrade -k` 保留，`sysupgrade -n` 清空。備份涵蓋 `/etc/config` 和你在 `/etc` 下加的東西，
`sysupgrade -b /tmp/backup.tar.gz` 產生的就是重刷時會還原的那份檔案。
</details>

<details><summary><b>怎麼裝額外套件？</b></summary>

來源已經寫在 `/etc/apk/repositories.d/distfeeds.list` 裡了：

```sh
apk update
apk add luci-app-xxx
```

首次開機會自動追加兩個自建來源——外掛來源 <https://opkg.tatalvpai.vip/> 和 kmods 來源
<https://kmod.tatalvpai.vip/>，後者依核心版本精確比對，所以 `kmod-*` 一定對應正在跑的核心。
公鑰已在 `/etc/apk/keys/`，不用手動匯入。
</details>

<details><summary><b>編譯要多久？為什麼有套件編譯失敗？</b></summary>

GitHub 上完整編譯約 2.5~4 小時；開了 `BUILD_FAST=y` 命中工具鏈快取會快不少。
`IGNORE_ERRORS="n m"` 允許個別套件失敗（主要是 clang 下的 `rtl88*au`、`xtables-addons`），
它們只是不進映像檔，不影響韌體完整性。完整日誌會作為每次執行的 `*-logs` artifact 上傳。
</details>

<details><summary><b>怎麼回覆出廠設定？</b></summary>

squashfs 映像：`firstboot -y && reboot`（或 系統 → 備份/刷機 → 執行重置）。
ext4 映像沒有 overlay 可重置，直接重刷映像檔。
</details>

<details><summary><b>預設密碼和 LAN 位址</b></summary>

`10.0.0.1`，`root` / `password`。改密碼用 `passwd`（或編譯時指定 `root_password`）；改 LAN 位址在
網路 → 介面 → LAN，或
`uci set network.lan.ipaddr='192.168.1.1' && uci commit network && reboot`。
</details>

## 🙏 鳴謝

下面這些是**這份建置真的會去抓**的專案（掃 `zerowrt/scripts/*` 裡的 `git clone` 和補丁來源統計出來的），
用了誰就謝誰：

| 專案 | 在這裡提供了什麼 |
| --- | --- |
| [openwrt/openwrt](https://github.com/openwrt/openwrt) 與 `luci` / `packages` / `routing` / `telephony` / `video` | 整個基礎原始碼樹和所有上游套件 |
| [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) | 腳本結構、補丁組織方式、kmods 打包、`key.tar.gz` 這一套 |
| [sbwml](https://github.com/sbwml)（40 多個儲存庫） | PassWall 合集（`openwrt_helloworld`）、mosdns、openlist2、diskman、dockerman、golang/rust、各類網卡驅動、autocore |
| [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) | BBRv3 與 LRNG 補丁（6.12 系列） |
| [Openwrt-Passwall/openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall) | PassWall / PassWall2 |
| [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | nikki（mihomo-meta） |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon 主題 |
| [eamonxg](https://github.com/eamonxg) | aurora / shadcn 主題及其設定外掛 |
| [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky) | Lucky |
| [kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf) | vmlinux BTF |
| [anothaDev](https://github.com/anothaDev) · [itsmaiGe](https://github.com/itsmaiGe) · [NXN-MAX](https://github.com/NXN-MAX) · [zzsj0928](https://github.com/zzsj0928) · [mrjoechen](https://github.com/mrjoechen) | 其餘 LuCI 主題（vantage / 7dollar / Athena / liquid / carbon） |
| [UnblockNeteaseMusic](https://github.com/UnblockNeteaseMusic) · [timsaya](https://github.com/timsaya) | 網易雲解鎖、Bandix |

## 📄 聲明

本儲存庫的建置腳本採用 **MIT 授權條款**，全文見 [LICENSE](LICENSE)。

```
Copyright (c) 2026 MinimaxFlora
```

建置過程中取得的內容各自保留原有授權條款：OpenWrt 本體及其官方 feed 為 GPL-2.0，其餘第三方套件與主題依各自上游專案（見鳴謝表）。刷機有風險，這些腳本不附帶任何擔保。
