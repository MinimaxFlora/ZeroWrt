# 构建参数与环境变量

## 命令行

```bash
bash zerowrt/build.sh <version> <device>
```

| 参数 | 取值 | 说明 |
| --- | --- | --- |
| `version` | `release` / `snapshot-25.12` | `release` = 最新 `v25.12.x` tag；`snapshot-25.12` = `openwrt-25.12` 分支 |
| `device` | `x86_64` | 目前只有这一个（`SUPPORTED_BOARDS`） |

## 环境变量

| 变量 | 默认 | 作用 |
| --- | --- | --- |
| `BUILD_FAST` | - | `y`：下载 `openwrt_caches` 的预编译工具链；失败自动退回全量编译 |
| `BUILD` | `y` | `n`：只生成 `.config` 然后退出（不编译） |
| `BUILD_TOOLCHAIN` | - | `y`：只编工具链并打包成 `toolchain-cache/*.tar.zst`（缓存仓库用） |
| `USE_GCC14/15/16` | 15 | 选 gcc 版本（`ZEROWRT_GCC_VERSION` 优先级更高） |
| `ENABLE_LTO` | - | `y`：`CONFIG_USE_LTO` + 内核 clang LTO 相关 |
| `ENABLE_MOLD` | - | `y`：用 mold 链接 |
| `ENABLE_BPF` | - | `y`：BPF/BTF 相关内核选项 + `kmod-sched-bpf` 等 |
| `ENABLE_LRNG` | - | `y`：写 `CONFIG_KERNEL_LRNG=y`，关掉 `urandom-seed`/`urngd` |
| `KERNEL_CLANG_LTO` | - | `y`：`CONFIG_KERNEL_CC="clang"` + kernel ThinLTO（需要 runner 装 clang） |
| `ENABLE_OTA` | - | `y`：生成 `ota-meta.json`（`embed_ota_meta.py`） |
| `ENABLE_UPX` | - | `y`：把 `upx_list.txt` 里的二进制用 UPX 压缩（`00` 里打 UPX 补丁） |
| `ENABLE_DPDK` | - | `y`：加 `generic/config-dpdk`（dpdk-tools 等） |
| `ENABLE_GLIBC` | - | `y`：配合 `25-config-<libc>-<device>` 用 glibc |
| `ENABLE_CCACHE` | - | `y`：`CONFIG_CCACHE=y`（注意别把它叫 `CCACHE`，见 troubleshooting） |
| `NO_KMOD` | - | `y`：不编内核模块（调试用） |
| `LAN` | `10.0.0.1` | 默认 LAN 地址（写进 `config_generate` 和 nginx） |
| `ROOT_PASSWORD` | `password` | 默认 root 密码（`openssl passwd -5`） |
| `ZEROWRT_MIRROR` | raw.githubusercontent | 配置/脚本/补丁的下载源。CI 里是 `http://127.0.0.1:8080`（caddy） |
| `ZEROWRT_GCC_VERSION` | 15 | 直接指定 gcc 版本（工作流用这个） |
| `ZEROWRT_TOOLCHAIN_URL` | `openwrt_caches` release | 工具链缓存地址 |
| `TOOLCHAIN_CACHE_REPO` | `MinimaxFlora/openwrt_caches` | 缓存仓库 |
| `TOOLCHAIN_CACHE_TAG` | `openwrt-25.12` | 缓存的 release tag |

## 默认那套（= r4s 的默认）

```
BUILD_FAST=y ENABLE_BPF=y ENABLE_LTO=y ENABLE_LRNG=y ENABLE_MOLD=y KERNEL_CLANG_LTO=y
```

对应工作流 `build_options` 的默认值。

## 本地示例

```bash
# 只验证配置
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64

# 完整构建（用缓存工具链）
USE_GCC16=y BUILD_FAST=y ENABLE_LTO=y ENABLE_MOLD=y ENABLE_BPF=y ENABLE_LRNG=y \
  KERNEL_CLANG_LTO=y LAN=10.0.0.1 ROOT_PASSWORD=password \
  bash zerowrt/build.sh release x86_64

# 不用缓存（从源码编工具链，慢 30-60 分钟）
USE_GCC16=y BUILD_FAST=n bash zerowrt/build.sh release x86_64

# 只为了刷新工具链缓存
BUILD_TOOLCHAIN=y ENABLE_LTO=y ENABLE_BPF=y ENABLE_MOLD=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64
# 产物: openwrt/toolchain-cache/toolchain_musl_x86_64_gcc-16.tar.zst
```

## 构建机依赖

```bash
sudo apt-get install -y build-essential clang flex bison g++ gawk \
  gcc-multilib g++-multilib gettext git libncurses-dev libssl-dev \
  python3-distutils rsync unzip zlib1g-dev file wget zstd
```

CI 用的是 `MinimaxFlora/actions@openwrt-build-setup` + `@install-llvm`（装 clang + lld + llvm）。

## 工作流输入

`.github/workflows/build-release.yml`（`workflow_dispatch`）：

| 输入 | 默认 | 说明 |
| --- | --- | --- |
| `device` | `x86_64` | |
| `version` | `release` | `release` / `snapshot-25.12` |
| `gcc_version` | `15` | `14` / `15` / `16` |
| `ccache` | `false` | 是否用 ccache 目录缓存 |
| `build_options` | 上面默认那套 | 空格分隔 |
| `lan_addr` | `10.0.0.1` | |
| `root_password` | `password` | |
| `release_tag` | 空 | 空则 `X86_64` / `X86_64-snapshot` |

还有定时任务：`schedule: 0 18 * * 5`（每周五 18:00 UTC）。

## 只编译一个包（调试用）

```bash
ZEROWRT_ONLY_PACKAGE=package/feeds/packages/xtables-addons \
  bash build.sh release x86_64
```

它会先跑 `tools/install` → `toolchain/install` → `target/linux/prepare` →
`target/linux/compile`，再只编指定的包（`V=s`），打印日志尾部和产出的 `.ko`。
适合验证某个包改动（比整机 3.5 小时快很多）。其他环境变量照旧。

## 外部仓库

构建会从这些仓库拉包（都可以替换成自己的 fork）：

| 路径 | 来源 |
| --- | --- |
| `package/system/autocore` | `sbwml/autocore-arm` |
| `package/new/default-settings` | `MinimaxFlora/default-settings` |
| `package/new/nft-fullcone` | `MinimaxFlora/nft-fullcone` |
| `package/new/natflow` | `MinimaxFlora/package_new_natflow` |
| `package/new/shortcut-fe` | `MinimaxFlora/shortcut-fe` |
| `package/new/nat6` | `sbwml/packages_new_nat6` |
| `feeds/luci/applications/luci-app-sqm` | `MinimaxFlora/luci-app-sqm` |
| `feeds/packages/net/xtables-addons` | `MinimaxFlora/kmod_packages_net_xtables-addons` |
| `feeds/packages/net/helloworld` | `sbwml/openwrt_helloworld` |
