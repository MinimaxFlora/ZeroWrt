# 贡献指南

本项目是 **ZeroWrt**：在 `openwrt/openwrt` 的 **v25.12.x** 之上做 x86_64 固件的构建脚本集合。
脚本结构参考 [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script)，但目标平台是
**x86/64 + 内核 6.12**。

在动手之前，建议先读：

1. [`docs/ai-quickstart.md`](docs/ai-quickstart.md) —— 5 分钟摸清仓库结构和关键约束
2. [`docs/architecture.md`](docs/architecture.md) —— 构建流程和目录职责
3. [`docs/troubleshooting.md`](docs/troubleshooting.md) —— 已知坑（很多"玄学失败"都有结论）

## 仓库结构（改代码前先看这张图）

```
build.sh -> zerowrt/build.sh        # 根目录是软链接, 保持和 r4s 一样的入口
zerowrt/
  build.sh                          # 主脚本: 拉 openwrt / feeds / 工具链缓存 / 跑脚本 / 编译
  scripts/00-prepare_base.sh        # 通用补丁(generic-25.12) + 各种 sed + 越界优化
  scripts/01-prepare_base-mainline.sh # autocore / vermagic / BBRv3 / LRNG / BTF 内核补丁
  scripts/02-prepare_package.sh     # 克隆第三方包(luci-app-*、驱动、helloworld…)
  scripts/05-fix-source.sh          # clang 与 gcc16 的源码级修补
  scripts/10-custom.sh              # 留给你自己的钩子
  scripts/gen_ota_index.py          # 生成 ota.json
  patch/                            # 所有补丁, 见 docs/kernel.md
  25-config-common                  # 所有设备共用的 .config 片段
  25-config-musl-x86                # x86_64 专属片段
  generic/                          # config-bpf / config-lto / config-mold / config-dpdk …
  files/  nginx/                    # 打包进固件的文件与 nginx 配置
```

## 本地构建

依赖（Debian/Ubuntu）：

```bash
sudo apt-get install -y build-essential clang flex bison g++ gawk gcc-multilib \
  g++-multilib gettext git libncurses-dev libssl-dev python3-distutils rsync unzip \
  zlib1g-dev file wget zstd
```

最小验证（只生成 `.config`，不编译）：

```bash
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y \
USE_GCC16=y bash zerowrt/build.sh release x86_64
```

完整构建：

```bash
USE_GCC16=y BUILD_FAST=y bash zerowrt/build.sh release x86_64
```

完整的参数表见 [`docs/build.md`](docs/build.md)。

## 改动的三条硬规则

### 1. 改了脚本就要重建工具链缓存

`BUILD_FAST=y` 会从 [MinimaxFlora/openwrt_caches](https://github.com/MinimaxFlora/openwrt_caches)
下载 `toolchain_musl_x86_64_gcc-<ver>[_ccache].tar.zst`。**缓存必须和脚本同源**，否则行为不可预期。

顺序永远是：

```
改脚本 → 推送 ZeroWrt → 触发 openwrt_caches 的 gcc14/15/16 → 三个都成功 → 再触发固件构建
```

`openwrt_caches` 那边的 workflow 改了自己的文件也会自动重跑（`on: push: paths:`）。

### 2. 内核补丁只针对 6.12

本项目的 target 是 `x86/64`，内核 **6.12**（`KERNEL_PATCHVER:=6.12`）。
`patch/kernel-6.12/{bbr3,lrng,btf}` 都是给 6.12 的；上游 6.18 的补丁**不能**直接搬。

应用顺序由 OpenWrt 决定：`backport-6.12` → `pending-6.12` → `hack-6.12`，
所以 LRNG 必须放在 `hack-6.12`（它要回退 backport）。

### 3. 不要动 `.config` 里的 `CONFIG_KERNEL_*` 和内核符号的边界

- `.config` 里的 `CONFIG_KERNEL_<SYM>` 会被 awk 转成内核 `.config.target` 里的 `CONFIG_<SYM>`
- 如果同时又用 `Kernel/Configure` hook 往里写同一个符号，就是**重复赋值** → kconfig
  会 `Restart config` 并交互提问，CI 没有 stdin 直接失败

这条坑踩过好几次，具体见 [`docs/troubleshooting.md`](docs/troubleshooting.md#1-kconfig-restart-config)。

## 提交规范

```
fix|feat|chore|docs|revert(scope): 一句话说明

正文写：现象 / 原因 / 怎么修的 / 验证方式
```

scope 常用：`kernel`、`clang`、`pkg`、`build`、`ci`、`release`、`deps`、`lrng`。

## 新增设备

1. 在 `zerowrt/` 放 `25-config-musl-<device>`
2. `zerowrt/build.sh` 的 `case "$device"` 加分支，并加进 `SUPPORTED_BOARDS`
3. `.github/workflows/build-release.yml` 的 `device` 选项加一项
4. `25-config-common` 里如果有 x86 专属项，挪到 `25-config-musl-x86`

## 安全

**仓库里有一个 apk 签名私钥**（`zerowrt/patch/key2.tar.gz` 里的 `private-key.pem`）。
它是公开的，任何人都能用它签出被本固件信任的包。请勿在公开仓库里放真实私钥——
细节和影响见 [`SECURITY.md`](SECURITY.md)。
