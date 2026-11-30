# 工具链缓存（openwrt_caches）

独立仓库：<https://github.com/MinimaxFlora/openwrt_caches>（分支 `main`，release tag `openwrt-25.12`）

## 为什么单独一个仓库

工具链（gcc/musl/binutils/mold/kernel-headers…）编一次要 30-60 分钟。缓存仓库把它编好、
打成 `tar.zst` 放进 release，固件构建只下载解压，省掉这段时间。

## 三个工作流

```
openwrt-25.12-build-toolchain-gcc14.yml
openwrt-25.12-build-toolchain-gcc15.yml
openwrt-25.12-build-toolchain-gcc16.yml
```

每个工作流：

```yaml
on:
  push:
    paths: [自己的 yml]        # 改了 workflow 就自动重建
  workflow_dispatch:
jobs:
  build:
    strategy:
      matrix:
        model: [x86_64]
        tag:   [{type: release, name: openwrt-25.12}]
        libc:  [musl]
        tools: [noccache, ccache]
    concurrency:
      group: toolchain-25.12-gcc16-${{ matrix.model }}-${{ matrix.tools }}
      cancel-in-progress: false
    steps:
      ...
      - name: Compile Toolchain
        run: |
          [ "${{ matrix.libc }}" = "glibc" ] && export ENABLE_GLIBC=y
          [ "${{ matrix.tools }}" = "ccache" ] && export ENABLE_CCACHE=y
          BUILD_TOOLCHAIN=y ENABLE_LTO=y ENABLE_BPF=y ENABLE_MOLD=y USE_GCC16=y \
            bash <(curl -fsS http://127.0.0.1:8080/zerowrt/build.sh) release x86_64
      - name: Upload toolchain cache
        uses: ncipollo/release-action@v1.21.0
```

一个版本 = 2 个 job（`noccache` + `ccache`），三个版本 = **6 个 job**。

## 资产命名

```
toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst
```

实际存在的 6 个：

```
toolchain_musl_x86_64_gcc-14.tar.zst
toolchain_musl_x86_64_gcc-14_ccache.tar.zst
toolchain_musl_x86_64_gcc-15.tar.zst
toolchain_musl_x86_64_gcc-15_ccache.tar.zst
toolchain_musl_x86_64_gcc-16.tar.zst
toolchain_musl_x86_64_gcc-16_ccache.tar.zst
```

每个 ~1.4-1.5 GB，内容就是构建目录里的 `./{build_dir,dl,staging_dir,tmp}`。
`build.sh` 下载后直接 `tar -I zstd -xf` 到当前目录。

## 顺序要求（重要）

```
改 ZeroWrt 脚本
   ↓
推 ZeroWrt
   ↓
缓存仓库重跑 gcc14/15/16（push 触发或手动 dispatch）
   ↓
三个都 success
   ↓
才触发 ZeroWrt 的 Build release
```

**缓存和脚本必须同源**。固件构建会先解缓存里的 `build_dir/`、`staging_dir/`，
如果缓存是旧脚本产出的，编译行为会和当前脚本不一致（尤其是 `target-modify`
改了 `CPU_CFLAGS`、或 toolchain 相关补丁变动时）。

## 本地生成 / 使用

```bash
# 生成（产物在 openwrt/toolchain-cache/）
BUILD_TOOLCHAIN=y ENABLE_LTO=y ENABLE_BPF=y ENABLE_MOLD=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64

# 使用（默认就在用）
BUILD_FAST=y bash zerowrt/build.sh release x86_64

# 换缓存地址
ZEROWRT_TOOLCHAIN_URL=https://example.com/toolchain \
  BUILD_FAST=y bash zerowrt/build.sh release x86_64
```

## 注意

- 缓存下载**没有哈希校验**，介意的话 `BUILD_FAST=n`
- 缓存下载失败不致命：会自动退回全量编译（更慢，但能出结果）
- `release-action` 用 `replacesArtifacts: true`，所以同名资产会被**覆盖**而不是新增
- 缓存仓库的 workflow 文件改了会自动重建（`push: paths:`），所以升级 action 版本可能会连锁触发一次
