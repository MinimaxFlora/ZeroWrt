# Toolchain cache (openwrt_caches)

Separate repository: <https://github.com/MinimaxFlora/openwrt_caches> (branch `main`, release tag
`openwrt-25.12`)

## Why a separate repository

The toolchain (gcc/musl/binutils/mold/kernel-headers...) takes 30-60 minutes to compile once. The
cache repository compiles it, packs it as `tar.zst` and puts it in a release; the firmware build
only downloads and unpacks it, saving that time.

## Three workflows

```
openwrt-25.12-build-toolchain-gcc14.yml
openwrt-25.12-build-toolchain-gcc15.yml
openwrt-25.12-build-toolchain-gcc16.yml
```

Each workflow:

```yaml
on:
  push:
    paths: [its own yml]        # rebuild automatically when the workflow changes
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

One version = 2 jobs (`noccache` + `ccache`), three versions = **6 jobs**.

## Asset naming

```
toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst
```

The 6 that actually exist:

```
toolchain_musl_x86_64_gcc-14.tar.zst
toolchain_musl_x86_64_gcc-14_ccache.tar.zst
toolchain_musl_x86_64_gcc-15.tar.zst
toolchain_musl_x86_64_gcc-15_ccache.tar.zst
toolchain_musl_x86_64_gcc-16.tar.zst
toolchain_musl_x86_64_gcc-16_ccache.tar.zst
```

Each is about 1.4-1.5 GB; its content is `./{build_dir,dl,staging_dir,tmp}` from the build
directory. `build.sh` downloads it and runs `tar -I zstd -xf` straight into the current directory.

## Ordering requirements (important)

```
Change the ZeroWrt scripts
   ↓
Push ZeroWrt
   ↓
Re-run gcc14/15/16 in the cache repository (push trigger or manual dispatch)
   ↓
All three succeed
   ↓
Only then trigger ZeroWrt's Build release
```

**The cache and the scripts must come from the same source.** The firmware build unpacks
`build_dir/` and `staging_dir/` from the cache first. If the cache was produced by older scripts,
compile behavior diverges from the current scripts (especially when `target-modify` changes
`CPU_CFLAGS`, or when toolchain-related patches change).

## Local generation / use

```bash
# generate (artifacts land in openwrt/toolchain-cache/)
BUILD_TOOLCHAIN=y ENABLE_LTO=y ENABLE_BPF=y ENABLE_MOLD=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64

# use (this is the default)
BUILD_FAST=y bash zerowrt/build.sh release x86_64

# override the cache URL
ZEROWRT_TOOLCHAIN_URL=https://example.com/toolchain \
  BUILD_FAST=y bash zerowrt/build.sh release x86_64
```

## Notes

- Cache downloads have **no checksum verification**; use `BUILD_FAST=n` if that matters
- A failed cache download is not fatal: it falls back to a full compile (slower, but produces a
  result)
- `release-action` uses `replacesArtifacts: true`, so an asset with the same name is **overwritten**
  rather than added
- Changing the cache repository's workflow file triggers a rebuild automatically (`push: paths:`),
  so bumping an action version may trigger a chained run
