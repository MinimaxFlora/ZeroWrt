<div align="center">

<p align="center">
  <img src="docs/assets/banner.jpg" alt="ZeroWrt">
</p>

<p align="center">
  <b>OpenWrt 25.12 · GCC 14/15/16 · 커널 BBRv3 + LRNG · OTA 내장</b><br>
  GitHub Actions 로 완전 자동 빌드되는 <b>x86_64</b> 펌웨어.
</p>

[![Build](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml/badge.svg)](https://github.com/MinimaxFlora/ZeroWrt/actions/workflows/build-release.yml)
[![Release](https://img.shields.io/github/v/release/MinimaxFlora/ZeroWrt?label=release&color=blue)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Downloads](https://img.shields.io/github/downloads/MinimaxFlora/ZeroWrt/total?label=downloads&color=success)](https://github.com/MinimaxFlora/ZeroWrt/releases)
[![Stars](https://img.shields.io/github/stars/MinimaxFlora/ZeroWrt?style=flat&color=yellow)](https://github.com/MinimaxFlora/ZeroWrt/stargazers)
[![Last commit](https://img.shields.io/github/last-commit/MinimaxFlora/ZeroWrt/openwrt-25.12?color=purple)](https://github.com/MinimaxFlora/ZeroWrt/commits/openwrt-25.12)

[![Kernel](https://img.shields.io/badge/kernel-6.12-informational)](#-커널-내부)
[![Target](https://img.shields.io/badge/target-x86%2F64%20%C2%B7%20EFI-informational)](#-다운로드-및-설치)
[![Toolchain](https://img.shields.io/badge/toolchain-gcc%2014%20%7C%2015%20%7C%2016-informational)](#-직접-빌드하기)
[![OTA](https://img.shields.io/badge/OTA-luci--app--ota-brightgreen)](https://github.com/MinimaxFlora/luci-app-ota)

[简体中文](README_zh.md) · [English](README.md) · [日本語](README_ja.md) · 한국어

[**다운로드**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) ·
[**미러 사이트**](https://ota.tatalvpai.vip/) ·
[**업데이트 인덱스**](https://ota.tatalvpai.vip/ota.json) ·
[**패키지 피드**](https://opkg.tatalvpai.vip/) ·
[**kmods 피드**](https://kmod.tatalvpai.vip/) ·
[**문서**](docs/README.md)

</div>

---

## ✨ 주요 특징

| | |
| --- | --- |
| 🧠 **커널** | 6.12 + **BBRv3**(패치 20개로 직접 업그레이드) + **LRNG**(30개) + BTF 수정, 모두 기본 활성화 |
| ⚙️ **툴체인** | gcc **14 / 15 / 16**, musl. **clang/LLVM** 커널 빌드 선택 가능(`KERNEL_CLANG_LTO`) |
| 🚀 **빌드** | GitHub Actions, 매주 금요일 18:00 UTC + 수동 실행. `BUILD_FAST` 로 미리 빌드된 툴체인 재사용(30~50분 절약) |
| 🔄 **OTA** | `luci-app-ota`: 확인 → 다운로드(SHA256 검증) → `sysupgrade -T` 사전 검사 → 설정 유지 업그레이드 |
| 📦 **피드** | 자체 **opkg** 피드와 **kmods** 피드. 첫 부팅 시 `distfeeds.list` 에 자동 등록 |
| 🔐 **서명** | 플러그인 인덱스, kmods 인덱스, 펌웨어 내장 공개키가 모두 **같은** EC P-256 키 |
| 📚 **문서** | `docs/` 아래 10편. 아키텍처부터 장애 사례까지, 명령은 그대로 실행 가능 |

## 📦 다운로드 및 설치

1. [**Releases**](https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64) 또는 [**미러 사이트**](https://ota.tatalvpai.vip/) 에서 최신 이미지 다운로드
2. 검증한 뒤 디스크나 USB 메모리에 기록(EFI 부팅):

   ```sh
   sha256sum -c sha256sums.txt                              # 먼저 검증
   gunzip -c zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz \
     | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
   ```

   Windows 에서는 balenaEtcher 또는 Rufus(**DD 모드**)로 압축을 푼 `.img` 를 기록합니다.

3. 부팅 후 브라우저로 <http://10.0.0.1/> 접속. SSH 는 `root` / `password`

   > 첫 로그인 직후 `passwd` 로 비밀번호를 바꾸세요. 빌드 시 `root_password` 로 지정할 수도 있습니다.

4. 디스크가 이미지보다 크면: **시스템 → DiskMan** 에서 루트 파티션 선택 후 *확장*, 재부팅

## 🔄 온라인 업데이트(OTA)

[luci-app-ota](https://github.com/MinimaxFlora/luci-app-ota) 가 내장되어 있어 USB 메모리가 필요 없습니다:

- LuCI → **시스템 → OTA Firmware Update**
- `/etc/ota/build.json` 과 <https://ota.tatalvpai.vip/ota.json> 의 항목을 비교
- 다운로드 후 SHA256 을 검증하고 `sysupgrade -T` 로 이미지를 사전 검사
- 기본적으로 설정을 유지하고 설치

명령줄 버전:

```sh
ota info            # 로컬 정보 + 마지막 확인 결과
ota check           # 인덱스를 받아 비교(matched_key / newer 확인)
ota download        # 백그라운드 다운로드
ota status          # JSON 진행률
ota apply --keep 1  # 기록, 설정 유지
```

> GitHub 다운로드가 느리면 **OTA → 설정** 에서 가속 사이트를 바꾸세요(기본 `gh-proxy.tatalvpai.vip`).

<details>
<summary><b>OTA 는 어떻게 연결되나</b></summary>

| 산출물 | 생성 주체 | 용도 |
| --- | --- | --- |
| `/etc/ota/build.json` | `build.sh` → `luci-app-ota/tools/embed_ota_meta.py` | 장치 키, 타깃, 빌드 시각 |
| `ota.json`(릴리스 첨부) | [`gen_ota_index.py`](zerowrt/scripts/gen_ota_index.py) | 장치별 항목 |
| `ota.json`(사이트) | [Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) | 장치가 실제로 받는 파일 |

빌드가 성공할 때마다 사이트의 `Update OTA index` 워크플로를 실행합니다. 장치는 후보 키 중
**build_date 가 가장 최신**인 항목을 고릅니다. 자세한 내용은 [`docs/ota.md`](docs/ota.md).

</details>

## 🧩 포함된 소프트웨어

| 분야 | 내용 |
| --- | --- |
| 프록시 / 라우팅 | PassWall, PassWall2(nftables TProxy), nikki(mihomo-meta), sing-box, Xray-core, shadowsocks-rust, SSR-libev, simple-obfs, v2ray-plugin, microsocks, ipt2socks, dns2socks, Haproxy, geoview |
| DNS | mosdns, smartdns, chinadns-ng, v2ray-geoip / geosite — 분할 DNS 즉시 사용 가능 |
| 서비스 | OpenList2, Lucky, frpc, ZeroTier, WireGuard, Samba4, SQM(CAKE), DDNS(Cloudflare / GoDaddy / FreeDNS), USB 프린터, AirConnect, qBittorrent |
| 저장소 | DiskMan, btrfs / XFS / exFAT / F2FS 도구, parted, smartmontools, zram-swap |
| 시스템 | ttyd(LAN 내 로그인 불필요), Argon / Brutal 테마(기본 Brutal), nano, yq, coreutils, Docker |
| 업데이트 | **luci-app-ota** 와 `ota` 명령 |

주요 LuCI 앱에는 중국어 간체 번역이 포함되어 있습니다.

## 🛠 직접 빌드하기

1. 이 저장소를 Fork
2. [`25-config-musl-x86`](zerowrt/25-config-musl-x86)(플랫폼), [`25-config-common`](zerowrt/25-config-common)(패키지), [`zerowrt/scripts/`](zerowrt/scripts) 수정
3. **Actions → Build release → Run workflow**

| 입력 | 의미 |
| --- | --- |
| `device` | `x86_64`(현재 유일한 타깃) |
| `version` | `release`(최신 v25.12.x 태그) 또는 `snapshot-25.12`(브랜치 추적) |
| `gcc_version` | `14` / `15` / `16` |
| `ccache` | ccache 사용 |
| `build_options` | 기본 `BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y` |
| `lan_addr` / `root_password` | 기본 LAN 주소와 root 비밀번호 |
| `release_tag` | 비우면 release 는 `X86_64`, snapshot 은 `X86_64-snapshot` |

빌드가 성공하면 펌웨어를 배포하고 `kmod-snapshot` 을 업로드한 뒤,
[openwrt_core](https://github.com/MinimaxFlora/openwrt_core) 와
[Zerowrt-Website](https://github.com/MinimaxFlora/Zerowrt-Website) 를 실행합니다.

로컬 빌드(Linux):

```sh
mkdir -p ~/build && cd ~/build
USE_GCC15=y BUILD_FAST=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y \
  bash /path/to/ZeroWrt/zerowrt/build.sh release x86_64
```

## 🔬 커널 내부

<details>
<summary><b>BBRv3 + LRNG + BTF: 패치 적용 방식</b></summary>

[sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) 와 같은 구성입니다. 패치는 이
저장소에 있고, [`01-prepare_base-mainline.sh`](zerowrt/scripts/01-prepare_base-mainline.sh) 가
`pushd` + `curl -Os` 로 `target/linux/generic/` 에 풀어 놓습니다. 적용 순서는 파일명 번호로 정해집니다.

| 패치 묶음 | 위치 | 역할 |
| --- | --- | --- |
| `010-bbr3-0001…0020` | `backport-6.12/` | `net/ipv4/tcp_bbr.c` 를 그대로 **BBRv3** 로 업그레이드 |
| `011-LRNG-0000…0029` | `hack-6.12/` | **LRNG** 난수 구현. 커널 옵션은 `01` 이 `config-6.12` 에 기록 |
| `990-btf-…`, `991-skip-…` | `hack-6.12/` | BTF 모듈 경고 억제, `struct module` 크기 검사 건너뛰기 |

세 묶음 모두 무조건 적용됩니다. BBRv3 는 새 설정 심볼을 만들지 않고(알고리즘 이름은 `bbr` 그대로),
LRNG 는 `hack/` 에 있어야 하며(`0026~0029` 는 OpenWrt 자체 backport 를 되돌리는 패치) 옵션은
`config-6.12` 에 써야 합니다. `CONFIG_KERNEL_LRNG` 를 쓰면 심볼이 중복되어 kconfig 가 대화형으로
질문하고 CI 가 멈춥니다.

</details>

<details>
<summary><b>clang 으로 커널 빌드(KERNEL_CLANG_LTO)</b></summary>

[`generic-25.12/0005`](zerowrt/patch/generic-25.12) 가 `CONFIG_KERNEL_CC` 를 추가하고, 값에 `clang` 이
있으면 `LD="ld.lld" LLVM=1 LLVM_IAS=1` 을 덧붙입니다. `build.sh` 는 세 줄만 기록합니다:

```ini
CONFIG_KERNEL_CC="clang"          # ccache 사용 시 "ccache clang"
CONFIG_EXTRA_OPTIMIZATION=""      # -falign-functions=32 는 gcc 전용
# CONFIG_PACKAGE_kselftests-bpf is not set
```

clang 이 컴파일하게 되는 패키지 세 개(`linux-atm`, `macremapper`, `netatop`)도 패치합니다
([`zerowrt/patch/clang/`](zerowrt/patch/clang)).

> 이름은 CLANG_LTO 지만 실제로는 커널을 clang/LLVM 으로 빌드하는 것이고, 커널 LTO 는 켜지 않습니다.

</details>

<details>
<summary><b>apk 서명 키(key.tar.gz)</b></summary>

[`zerowrt/patch/key.tar.gz`](zerowrt/patch/key.tar.gz) 에는 **이 프로젝트 자체의** EC P-256 키가 들어 있습니다:

| 파일 | 용도 |
| --- | --- |
| `private-key.pem` | `apk mkndx --sign` 으로 `packages.adb` 서명 |
| `public-key.pem` | `package/base-files` 가 `/etc/apk/keys/` 에 설치 |
| `kmod-sign` | kmods 인덱스를 다시 만들고 서명 |

`rules.mk` 에 `BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem` 이 고정되어 있어, 소스 트리 루트에 풀고
`CONFIG_SIGNED_PACKAGES` 만 켜면 됩니다. **플러그인 피드와 kmods 피드가 같은 키를 씁니다.**

키 교체:

```sh
openssl ecparam -genkey -name prime256v1 -noout -out private-key.pem
openssl ec -in private-key.pem -pubout -out public-key.pem
tar --owner=0 --group=0 -czf key.tar.gz ./kmod-sign ./private-key.pem ./public-key.pem
```

> ⚠️ 공개 저장소에 개인키를 두면 누구나 여러분의 펌웨어가 신뢰하는 패키지에 서명할 수 있습니다.
> 저장소를 private 으로 두거나 tarball 을 secret 으로 옮기세요.

</details>

<details>
<summary><b>툴체인 캐시 / gcc 16 / clang 에서 실패하는 패키지</b></summary>

미리 빌드한 툴체인은 [openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches) 에 있습니다:

```
toolchain_{musl|glibc}_{x86_64|aarch64_generic}_gcc-{14|15|16}[_ccache].tar.zst
```

`BUILD_FAST=y` 이면 먼저 캐시를 받아(태그 `openwrt-25.12`) 30~50분을 절약하고, 없으면 전체 툴체인
빌드로 돌아갑니다. 주소는 `ZEROWRT_TOOLCHAIN_URL` 로 바꿀 수 있습니다.

gcc 16 에는 [`0013-toolchain-gcc-add-support-for-GCC-16.patch`](zerowrt/patch/generic-25.12) 가
필요합니다. `make defconfig` 후 요청한 버전이 실제로 선택됐는지 확인하고, 아니면 즉시 실패합니다.

`IGNORE_ERRORS="n m"` 덕분에 패키지 하나가 실패해도 빌드 전체가 멈추지 않습니다. `xtables-addons`,
`coova-chilli`, `rtl8812au-ct`, `rtl8852au`, `rtl8822cs`, `jool` 은 clang 에서 건너뛸 수 있습니다
(이미지에 포함되지 않을 뿐, 펌웨어 자체는 완전합니다).

</details>

## 📚 문서

| 문서 | 내용 |
| --- | --- |
| [`docs/ai-quickstart.md`](docs/ai-quickstart.md) | **여기부터(AI / 신규 사용자)** : 구조, 빌드 흐름, 필수 규칙 |
| [`docs/architecture.md`](docs/architecture.md) | 빌드 한 번에 실제로 일어나는 일 |
| [`docs/build.md`](docs/build.md) | 모든 플래그 / 환경 변수, 로컬 빌드 |
| [`docs/kernel.md`](docs/kernel.md) | BBRv3 / LRNG / BTF 패치, olddefconfig 훅, clang 커널 |
| [`docs/ota.md`](docs/ota.md) | 인덱스 스키마, 장치 키 매칭, OTA 전체 경로 |
| [`docs/kmods.md`](docs/kmods.md) | 자체 kmods 피드: vermagic, 서명, 릴리스, 동기화 |
| [`docs/toolchain-cache.md`](docs/toolchain-cache.md) | 캐시 저장소, 이름 규칙, 순서 |
| [`docs/release.md`](docs/release.md) | 릴리스 산출물, 이미지 이름, 배포 절차 |
| [`docs/firewall4.md`](docs/firewall4.md) | Firewall4 fullcone / 사용자 정의 nft |
| [`docs/troubleshooting.md`](docs/troubleshooting.md) | 알려진 실패 유형과 결론 |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | 커밋 규칙과 세 가지 원칙 |
| [`SECURITY.md`](SECURITY.md) | 취약점 신고와 알려진 위험 |

## ❓ 자주 묻는 질문

<details><summary><b>EFI 인가요, 레거시 BIOS 인가요?</b></summary>

둘 다 배포합니다. UEFI 는 `*-squashfs-combined-efi.img.gz`(권장), 레거시 BIOS 는
`*-squashfs-combined.img.gz` 를 고르세요. `ext4-*` 변형과 rootfs 전용 이미지도 있습니다.
</details>

<details><summary><b>디스크가 이미지보다 큽니다</b></summary>

첫 부팅 후 DiskMan 으로 overlay 를 확장하세요(또는 `cfdisk` + `resize2fs` / `mkfs.f2fs`).
</details>

<details><summary><b>OTA 에서 "이 장치용 펌웨어가 인덱스에 없습니다" 라고 나옵니다</b></summary>

장치 키가 맞지 않습니다. OTA 화면의 *Device key* 를 확인해
<https://ota.tatalvpai.vip/ota.json> 에 있는지 보세요. **OTA → 설정** 에서 직접 지정할 수도 있습니다.
</details>

<details><summary><b>다른 장치를 추가하려면</b></summary>

`zerowrt/25-config-musl-<device>` 를 추가하고, `build.sh` 의 `case "$device"` 에 한 줄,
`SUPPORTED_BOARDS` 에 이름, `.github/workflows/build-release.yml` 의 `device` 선택지에 추가하면 됩니다.
</details>

## 🙏 감사의 글

아래는 이 빌드가 실제로 가져오는 프로젝트입니다(`zerowrt/scripts/*` 의 `git clone` 과 패치 출처를
집계한 목록).

| 프로젝트 | 여기서의 역할 |
| --- | --- |
| [openwrt/openwrt](https://github.com/openwrt/openwrt) + `luci` / `packages` / `routing` / `telephony` / `video` | 기본 소스 트리와 모든 업스트림 패키지 |
| [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script) | 스크립트 구조, 패치 구성, kmods 패키징, `key.tar.gz` 방식 |
| [sbwml](https://github.com/sbwml)(40개 이상 저장소) | PassWall 묶음(`openwrt_helloworld`), mosdns, openlist2, diskman, dockerman, golang/rust, 각종 드라이버, autocore |
| [QiuSimons/YAOF](https://github.com/QiuSimons/YAOF) | BBRv3 / LRNG 패치(6.12 계열) |
| [Openwrt-Passwall/openwrt-passwall](https://github.com/Openwrt-Passwall/openwrt-passwall) | PassWall / PassWall2 |
| [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | nikki(mihomo-meta) |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon 테마 |
| [eamonxg](https://github.com/eamonxg) | aurora / shadcn 테마와 설정 앱 |
| [gdy666/luci-app-lucky](https://github.com/gdy666/luci-app-lucky) | Lucky |
| [kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf) | vmlinux BTF |
| [anothaDev](https://github.com/anothaDev) · [itsmaiGe](https://github.com/itsmaiGe) · [NXN-MAX](https://github.com/NXN-MAX) · [zzsj0928](https://github.com/zzsj0928) · [mrjoechen](https://github.com/mrjoechen) | 그 밖의 LuCI 테마(vantage / 7dollar / Athena / liquid / carbon) |
| [UnblockNeteaseMusic](https://github.com/UnblockNeteaseMusic) · [timsaya](https://github.com/timsaya) | NetEase 제한 해제, Bandix |

| [OpenWrt](https://github.com/openwrt/openwrt) | [sbwml](https://github.com/sbwml/r4s_build_script) | [QiuSimons](https://github.com/QiuSimons/YAOF) | [PassWall](https://github.com/Openwrt-Passwall/openwrt-passwall) |
| :-------------: | :-------------: | :-------------: | :-------------: |
| <img width="100" src="https://avatars.githubusercontent.com/u/2528830?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/16485166?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/45143996?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/253070042?v=4"/> |
| [nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) | [Argon](https://github.com/jerrykuku/luci-theme-argon) | [aurora](https://github.com/eamonxg/luci-theme-aurora) | [Lucky](https://github.com/gdy666/luci-app-lucky) |
| <img width="100" src="https://avatars.githubusercontent.com/u/198439251?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/9485680?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/114069097?v=4"/> | <img width="100" src="https://avatars.githubusercontent.com/u/2849711?v=4"/> |

## 📄 라이선스

각 구성 요소의 라이선스는 업스트림을 따릅니다. 이 저장소의 스크립트는 있는 그대로 제공되며
어떤 보증도 하지 않습니다. 펌웨어 기록에는 항상 위험이 따릅니다.
