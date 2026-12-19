<div align="center">

<p align="center">
  <img src="assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 24.10 + 25.12 · x86-64 + rockchip · nginx + Argon · 서명 패키지 피드</b><br>
  공식 ImageBuilder에서 GitHub Actions로 완전 자동 빌드되는 <b>ZeroWrt</b> 펌웨어.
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

[简体中文](README_zh.md) · [繁體中文](README_zh_TW.md) · [English](README.md) · [日本語](README_ja.md) · 한국어

[**다운로드**](https://github.com/MinimaxFlora/ZeroWrt/releases) · [**빌드**](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build.yml) · [**package 피드**](https://package.tatalvpai.vip/) · [**helloworld 피드**](https://opkg.tatalvpai.vip/) · [**문서**](docs/README.md)

</div>

---

**ZeroWrt**는 **ZeroWrt** 펌웨어를 빌드합니다. x86-64와 rockchip(NanoPi R2S/R4S/R5S, R76S는 25.12 전용)용 바로 플래싱 가능한 OpenWrt 이미지로, 공식 ImageBuilder를 이용해 GitHub Actions에서 전자동으로 생성됩니다. 릴리스 태그는 베이스 OpenWrt 버전과 대응합니다(`v25.12.6`은 OpenWrt 25.12.6).

## ✨ 하이라이트

|  |  |
| --- | --- |
| 🔄 **버전 자동 감지** | 워크플로가 매일 OpenWrt 24.10.x와 25.12.x 최신 버전을 감지하고 새 버전이 있을 때만 빌드합니다 |
| 📦 **공식 ImageBuilder** | [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder)로 공식 tarball에서 sha256 검증 후 빌드. Docker 불필요, 전체 소스 빌드 불필요 |
| 🌐 **서명된 피드** | 서드파티 패키지는 서명된 [openwrt_helloworld](https://github.com/MinimaxFlora/openwrt_helloworld)와 [openwrt_package](https://github.com/MinimaxFlora/openwrt_package)에서 가져오며 공유 서명 키가 내장되어 있습니다 |
| 🧾 **내용 검증** | `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>`의 패키지가 manifest에 없으면 빌드가 실패합니다 |
| 🏷️ **추적 가능한 릴리스** | 태그와 릴리스는 OpenWrt 버전 이름이며 SHA256과 패키지 manifest를 첨부합니다 |
| 🔄 **OTA 온라인 업데이트** | luci-app-ota 내장, 업데이트 인덱스 사전 설정(ota.tatalvpai.vip). LuCI에서 확인·업그레이드 |

## ⬇️ 다운로드와 플래싱

[Releases](https://github.com/MinimaxFlora/ZeroWrt/releases)에서 최신 이미지를 받아 `sha256sums.txt`로 검증한 뒤 기기에 맞는 이미지를 플래싱하세요(x86-64: `*-squashfs-combined.img.gz`(BIOS) 또는 `*-squashfs-combined-efi.img.gz`(UEFI), NanoPi: 보드에 맞는 `rockchip-armv8-friendlyarm_nanopi-*` 이미지. R76S는 25.12 전용).

## ⚙️ 기본 설정

|  |  |
| --- | --- |
| 관리 주소 | `10.0.0.1` |
| 사용자 이름 / 비밀번호 | `root` / `password` — **첫 로그인 후 바로 변경하세요** |
| 웹 서버 / 테마 | nginx + LuCI, Argon 테마 |
| Rootfs 크기 | 1024 MB |
| 대상 | x86-64(generic), rockchip-armv8(NanoPi R2S/R4S/R5S, R76S는 25.12 전용) |

## 📦 포함 패키지

전체 목록은 [`config/24-config-common`](config/24-config-common) / [`config/25-config-common`](config/25-config-common) + 해당 `config/<24|25>-config-musl-<x86_64|rockchip>`에 있으며 매 빌드마다 manifest와 대조합니다:

| 분류 | 패키지 |
| --- | --- |
| **코어 & 웹** | `dnsmasq-full` · `luci-compat` · `ip-full` · `kmod-tun` · `kmod-inet-diag` · `kmod-nft-tproxy` · `kmod-nft-socket` · `openssh-sftp-server` · `apk-openssl` · `libustream-openssl` · `luci-nginx` · `luci-theme-argon` · `luci-app-argon-config` |
| **LuCI 앱** | `luci-app-ttyd` · `luci-app-homeproxy` · `luci-app-nikki` · `luci-app-mosdns` · `luci-app-socat` · `luci-app-ramfree` · `luci-app-quickfile` · `luci-app-diskman` · `luci-app-adguardhome` · `luci-app-dockerman` · `luci-app-nlbwmon` · `luci-app-ddns` · `luci-app-natmap` · `luci-app-samba4` · `luci-app-upnp` · `luci-app-watchcat` · `luci-app-wol` · `luci-app-frpc` · `luci-app-eqos` · `luci-app-sqm` · `luci-app-zerotier` · `luci-app-netspeedtest` · `luci-app-daeuniverse` · `luci-app-airconnect` · `luci-app-ota` · `luci-app-ap-modem` · `luci-app-rtp2httpd` · `luci-app-webdav` · `luci-app-vlmcsd` · `luci-app-commands` |
| **DDNS** | `ddns-scripts` · `ddns-scripts-services` · `ddns-scripts-cloudflare` · `ddns-scripts-dnspod` · `ddns-scripts-aliyun` (25.12 전용) |
| **시스템 & 도구** | `speedtest-cli` · `vmlinux-btf` · `zram-swap` · `ethtool` · `qrencode` · `usbmuxd` · `rtp2httpd` · `vlmcsd` |
| **드라이버 & 프로토콜** | `kmod-fs-f2fs` · `luci-proto-wireguard` · `ppp` · `ppp-mod-pppoe` · `luci-proto-ppp` · `kmod-usb-net-rndis` · `kmod-usb-net-ipheth` · `kmod-usb-net-cdc-ether` |
| **플랫폼** | `autocore-x86` (x86-64 전용) · `autocore-arm` (rockchip 전용) · `kmod-tcp-bbr` (rockchip 전용, x86-64는 BBRv3) · `kmod-tcp-bbr3` (x86-64 전용) · `kmod-hwmon-pwmfan` (rockchip 전용) |
| **x86-64 드라이버** | `kmod-igc` · `kmod-igb` · `kmod-e1000e` · `kmod-i40e` · `kmod-iavf` · `kmod-ixgbe` · `kmod-ixgbevf` · `kmod-r8169` · `kmod-r8125` · `kmod-usb-net-rtl8152` · `r8152-firmware` · `kmod-mlx4-core` · `kmod-mlx5-core` · `kmod-vmxnet3` · `kmod-drm-i915` · `i915-firmware-dmc` |
| **중국어 간체 i18n** | `luci-i18n-ttyd-zh-cn` · `luci-i18n-base-zh-cn` · `luci-i18n-firewall-zh-cn` · `luci-i18n-package-manager-zh-cn` · `luci-i18n-argon-config-zh-cn` · `luci-i18n-homeproxy-zh-cn` · `luci-i18n-nikki-zh-cn` · `luci-i18n-mosdns-zh-cn` · `luci-i18n-socat-zh-cn` · `luci-i18n-ramfree-zh-cn` · `luci-i18n-quickfile-zh-cn` · `luci-i18n-diskman-zh-cn` · `luci-i18n-adguardhome-zh-cn` · `luci-i18n-dockerman-zh-cn` · `luci-i18n-nlbwmon-zh-cn` · `luci-i18n-ddns-zh-cn` · `luci-i18n-natmap-zh-cn` · `luci-i18n-samba4-zh-cn` · `luci-i18n-upnp-zh-cn` · `luci-i18n-watchcat-zh-cn` · `luci-i18n-wol-zh-cn` · `luci-i18n-frpc-zh-cn` · `luci-i18n-eqos-zh-cn` · `luci-i18n-netspeedtest-zh-cn` · `luci-i18n-commands-zh-cn` · `luci-i18n-daeuniverse-zh-cn` · `luci-i18n-airconnect-zh-cn` · `luci-i18n-ota-zh-cn` · `luci-i18n-ap-modem-zh-cn` · `luci-i18n-rtp2httpd-zh-cn` · `luci-i18n-webdav-zh-cn` · `luci-i18n-vlmcsd-zh-cn` |

## 🔨 직접 빌드

저장소를 fork한 뒤 **Actions → Build ZeroWrt firmware → Run workflow**를 실행하세요. 수동 실행하면 현재 버전을 항상 다시 빌드해 재공개합니다. 기존의 같은 버전 release와 tag는 자동으로 삭제된 뒤 다시 생성됩니다. 패키지 변경은 `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>`를 편집하세요(각 패키지는 해당 설정을 포함하는 시리즈와 아키텍처의 공식 피드나 서명 피드에 있어야 합니다).

## 🧩 작동 방식

1. `scripts/detect-version.sh`가 downloads.openwrt.org에서 최신 24.10.x와 25.12.x를 확인합니다.
2. 예약 및 push 실행에서는 release `v<버전>`이 이미 있는 버전을 건너뜁니다. 수동 실행에서는 항상 다시 빌드해 재공개합니다.
3. [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder)가 패키지 목록, LAN IP `10.0.0.1`, 기본 비밀번호(해시만 내장)로 빌드합니다.
4. `scripts/assert-manifest.sh`가 모든 패키지 존재를 검증합니다.
5. 이미지를 `zerowrt-<버전>-…`으로 바꾸고 체크섬과 함께 tag + release `v<버전>`로 공개합니다.

## 📚 문서

Agent/기여자 문서는 [`docs/`](docs/README.md)에 있습니다——[`docs/ai-quickstart.md`](docs/ai-quickstart.md)부터 읽으세요.

## ❓ 자주 묻는 질문

**새 릴리스가 없는 이유는?**

업스트림이 두 시리즈 모두 새 포인트 릴리스를 아직 내지 않아 매일 검사가 건너뜁니다.

**IP나 비밀번호를 바꿀 수 있나요?**

fork의 `.github/workflows/build.yml`에서 `lan_ip` / `root_password`를 편집하거나 플래싱 후 라우터에서 변경하세요.

**패키지는 어디서 오나요?**

공식 OpenWrt 피드와 자체 서명 피드 2곳입니다. 도메인과 서명 키가 펌웨어에 내장되어 플래싱 후에도 패키지 관리자(24.10은 `opkg`, 25.12는 `apk`)를 쓸 수 있습니다.

## 🙏 감사

[OpenWrt](https://openwrt.org), [gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder), 위 피드 위에 구축되었습니다. 업스트림 작성자분들께 감사드립니다.

## 📄 라이선스

이 저장소의 빌드 스크립트는 **MIT 라이선스**로 배포됩니다 — [LICENSE](LICENSE)를 참조하세요.

```
Copyright (c) 2026 MinimaxFlora
```

빌드에 포함되는 모든 것은 각자의 라이선스를 유지합니다: OpenWrt와 공식 피드는 GPL-2.0이며,
모든 서드파티 패키지나 테마는 해당 업스트림 프로젝트를 따릅니다(감사의 글 참조).
펌웨어 플래싱에는 항상 위험이 따릅니다. 이 스크립트에는 어떤 종류의 보증도 없습니다.
