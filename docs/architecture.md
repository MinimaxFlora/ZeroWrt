# 架构：一次构建发生了什么

## 全景

```
GitHub Actions (build-release.yml)                本地
        │                                           │
        └──────────────► zerowrt/build.sh ◄─────────┘
                              │
      ┌───────────────────────┼────────────────────────────┐
      │                       │                            │
  拉取脚本               克隆源码                     工具链
  (mirror)              openwrt v25.12.x           openwrt_caches
      │                       │                    toolchain_*.tar.zst
      ▼                       ▼                            │
  00/01/02/05/10  ──────► 打补丁 / 改源码 / 加包             │
      │                       │                            │
      └──────────► 拼 .config (common + 设备 + generic)  ◄──┘
                              │
                        make defconfig
                              │
                       校验 CONFIG_GCC_USE_VERSION_16=y
                              │
                   解 key.tar.gz → CONFIG_SIGNED_PACKAGES=y
                              │
                        make -j world
                              │
                     bin/targets/x86/64/*  +  ota-meta.json
```

## 阶段 1：`build.sh` 的前半段（拉取与准备）

1. **解析参数**：`release|snapshot-25.12` + `x86_64`，一堆 `ENABLE_*` 环境变量。
   gcc 版本来源优先级：`ZEROWRT_GCC_VERSION` > `USE_GCC16/USE_GCC15/USE_GCC14` > 默认 15。
2. **镜像源**：默认 `raw.githubusercontent.com/MinimaxFlora/ZeroWrt/openwrt-25.12`；
   `ZEROWRT_MIRROR` 可覆盖；探活失败自动回退。CI 里 caddy 起在 `127.0.0.1:8080`。
3. **克隆源码**：`release` → `git clone -b v25.12.x --depth=1`；`snapshot-25.12` → 分支。
4. **feeds**：写 `feeds.conf`，packages/luci/routing/telephony/video 全部 **pin 到固定 commit**。
5. **工具链缓存**（`BUILD_FAST=y`）：下载 `toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst`
   解到当前目录（内含 `build_dir/ dl/ staging_dir/ tmp/`）。
6. **拼 `.config`**：`25-config-common` + `25-config-musl-<device>` + `generic/config-*`
   （按 `ENABLE_BPF/LTO/MOLD/DPDK/WWAN/GLIBC` 选）+ 脚本写入的开关（`CONFIG_TARGET_*`、
   `CONFIG_SIGNED_PACKAGES`、`CONFIG_GCC_USE_VERSION_*`…）。
7. `make defconfig`，然后**校验** `CONFIG_GCC_USE_VERSION_16=y` 真的在 `.config` 里
   （不在就说明 gcc16 补丁没生效，直接退出）。

## 阶段 2：五个脚本（顺序固定）

| 脚本 | 职责 | 典型动作 |
| --- | --- | --- |
| `00-prepare_base.sh` | 通用改造 | 打 15 个 `generic-25.12` 补丁 + 8 个 `patch/luci` 界面补丁 + `patch/firewall4` 补丁组 + clone `nft-fullcone`/`nat6`/`natflow`/`shortcut-fe`；UPX/mold/LTO 的 sed；`target-modify`（`CPU_CFLAGS=-O2 -mtune=generic`）；`wireless-regdb` 6GHz；LAN IP、主机名、时区、root 密码 |
| `01-prepare_base-mainline.sh` | 内核与平台 | 克隆 autocore；`.vermagic` 处理；BBRv3 20 个 → `backport-6.12`；LRNG 30 个 → `hack-6.12`；BTF 2 个 → `hack-6.12`；**插入 olddefconfig hook** |
| `02-prepare_package.sh` | 加第三方包 | 克隆 golang/rust/node/docker/luci-app-*/驱动/helloworld…；改默认配置 |
| `05-fix-source.sh` | 修编译 | clang 段（xtables-addons / netatop / dmx_usb_module / macremapper / coova-chilli / linux-atm，Realtek 标 `@BROKEN`）；gcc15/16 段（xl2tpd、elfutils、libwebsockets、bash）；libsodium、haproxy、ksmbd |
| `10-custom.sh` | 用户钩子 | 默认空，留给你自己 |

## 阶段 3：`.config` 的合并规则

```
25-config-common        ← 共用包清单（luci、nginx、docker、主题…）
25-config-musl-x86      ← 目标平台（CONFIG_TARGET_x86=y 等）+ 分区大小
generic/config-bpf      ← ENABLE_BPF=y 时追加
generic/config-lto      ← ENABLE_LTO=y
generic/config-mold     ← ENABLE_MOLD=y
generic/config-dpdk     ← ENABLE_DPDK=y
generic/config-wwan     ← 默认追加
scripts/* 里的 echo      ← TARGET、SIGNED_PACKAGES、GCC_USE_VERSION、CCACHE…
```

后写的覆盖先写的；`make defconfig` 再按 Kconfig 依赖关系收敛一次。

## 阶段 4：编译与收尾

- `make -j$(nproc+1) IGNORE_ERRORS="n m"`（stdout 用 `tee` 落盘，供失败诊断用）
- 失败时：`dump_package_logs` + `diag_failed_pkgs_from_log`（对失败包逐个 `V=s` 复编）
- 成功时：`prepare_ota_meta`（调 `luci-app-ota/tools/embed_ota_meta.py` 生成 `ota-meta.json`），
  再把 `ota-meta.json` 复制到 `bin/targets/x86/64/`
- 判定成功：`bin/targets/*/*/sha256sums` 存在

## 阶段 5：workflow 的打包

```
Compile OpenWrt → Prepare firmware files(改名 zerowrt-*, 收 manifest/config) →
Generate OTA index(gen_ota_index.py --dir rom) → Create release notes →
Upload package build logs(always) → Upload artifact → ncipollo/release-action
```

命名规则：`openwrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz`
→ 去掉 `openwrt-<ver>-` 前缀，加 `zerowrt-` 前缀
→ `zerowrt-x86-64-generic-squashfs-combined-efi.img.gz`。

## 设计取舍

| 取舍 | 原因 |
| --- | --- |
| 只支持 x86_64 | `25-config-musl-r4s` 的脚手架留在 `build.sh` 注释里，但没有对应配置，不维护 |
| 内核补丁无条件打 | BBRv3/LRNG/BTF 不设开关，和 r4s 一致；`ENABLE_LRNG` 只负责写 `CONFIG_KERNEL_LRNG` 和关 `urandom-seed`/`urngd` |
| 工具链缓存外置 | 工具链 30-60 分钟，缓存后固件构建从 3h 降到 ~3h（大头在包编译），但省了重复编工具链 |
| `IGNORE_ERRORS` | 跟 r4s 一样容忍非关键包失败；但依赖包失败仍会中断，所以脚本要能打印失败原因 |

## 阶段 N：kmods 打包与分发

`make` 结束后 `build.sh` 还会做一件事（`NO_KMOD=y` 时跳过）：

```bash
kmodpkg_name="${kernel_version}~${kmod_hash}-r1"   # 与 kernel 包版本同源
cp -a bin/targets/x86/64/packages "$kmodpkg_name"
bash kmod-sign "$kmodpkg_name"                     # 重建 + 签名 packages.adb
tar zcf "x86_64-${kmodpkg_name}.tar.gz" "$kmodpkg_name"
```

然后 workflow：

```
Upload kmods to kmod-snapshot  →  repository_dispatch "sync"
                                    ├─ openwrt_core      → kmod.tatalvpai.vip
                                    └─ Zerowrt-Website   → ota.tatalvpai.vip/ota.json
```

`kmod_hash` 就是写进 `.vermagic` 的那个 md5，所以目录名、kernel 包版本、固件里
`grep kernel /etc/apk/world` 三者一致，`default-settings` 才能直接拼出源地址。
详见 [`kmods.md`](kmods.md)。
