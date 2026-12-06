#!/bin/bash
#
# ZeroWrt build script
# ---------------------------------------------------------------------------
# Usage
#   bash build.sh <release|snapshot-25.12> [device]
#
# Examples
#   bash build.sh release x86_64          # clone the latest v25.12.x release tag
#   bash build.sh snapshot-25.12 x86_64   # clone the openwrt-25.12 dev branch
#
# Common environment variables
#   USE_GCC14=y | USE_GCC15=y | USE_GCC16=y   gcc version, default 15
#   ZEROWRT_GCC_VERSION=16  same as above (higher priority, lets a workflow pass the version directly)
#   BUILD_FAST=y        download the prebuilt toolchain (MinimaxFlora/openwrt_caches)
#   BUILD_TOOLCHAIN=y   build the toolchain only, pack it into toolchain-cache/ (for the cache repo)
#   BUILD=n             generate .config only, do not compile
#   ENABLE_LTO / ENABLE_MOLD / ENABLE_BPF / ENABLE_GLIBC / ENABLE_CCACHE / ENABLE_OTA
#   ENABLE_LRNG / ENABLE_UPX / ENABLE_DPDK / KERNEL_CLANG_LTO / NO_KMOD
#   LAN=10.0.0.1  ROOT_PASSWORD=xxx
#   ZEROWRT_MIRROR=<url>   download source for configs and scripts, default raw.githubusercontent.com
#   ZEROWRT_TOOLCHAIN_URL=<url> toolchain cache location, default MinimaxFlora/openwrt_caches
# ---------------------------------------------------------------------------
export RED_COLOR='\e[1;31m'
export GREEN_COLOR='\e[1;32m'
export YELLOW_COLOR='\e[1;33m'
export BLUE_COLOR='\e[1;34m'
export PINK_COLOR='\e[1;35m'
export SHAN='\e[1;33;5m'
export RES='\e[0m'


# Find failed packages in the build log, rebuild each once with V=s and print the real error
diag_failed_pkgs_from_log() {
    local p
    local log=/tmp/zw-build.log
    [ -f "$log" ] || return 0
    local plist
    plist=$(grep -oE 'ERROR: package/[^ ]+ failed to build' "$log" 2>/dev/null \
            | awk '{print $2}' | sort -u)
    [ -z "$plist" ] && { echo "  (no failed package found in log)"; return 0; }
    for p in $plist; do
        echo -e "\n${YELLOW_COLOR}===== verbose retry: $p =====${RES}"
        make "$p/compile" V=s 2>&1 | tail -n 30
    done
}

dump_package_logs() {
    [ -d logs/package ] || return 0
    echo -e "\n${YELLOW_COLOR}Package build logs (only ones mentioning an error)${RES}"
    local found=0 f
    while IFS= read -r f; do
        if grep -qiE '(^|[^a-zA-Z])error([^a-zA-Z]|$)' "$f" 2>/dev/null; then
            found=1
            echo -e "\n===== $f ====="
            tail -n 30 "$f"
        fi
    done < <(find logs/package -type f -name '*.txt' 2>/dev/null)
    [ "$found" = "0" ] && echo "  (none)"
}

GROUP=
group() {
    endgroup
    echo "::group::  $1"
    GROUP=1
}
endgroup() {
    if [ -n "$GROUP" ]; then
        echo "::endgroup::"
    fi
    GROUP=
}

# Download source for configs and scripts: caddy serves http://127.0.0.1:8080 in CI, locally raw.githubusercontent.com
ZEROWRT_REPO=${ZEROWRT_REPO:-MinimaxFlora/ZeroWrt}
ZEROWRT_BRANCH=${ZEROWRT_BRANCH:-openwrt-25.12}
default_mirror="https://raw.githubusercontent.com/${ZEROWRT_REPO}/${ZEROWRT_BRANCH}"
mirror="${ZEROWRT_MIRROR:-$default_mirror}"

# Check root
if [ "$(id -u)" = "0" ]; then
    export FORCE_UNSAFE_CONFIGURE=1 FORCE=1
fi

# Start time
starttime=$(date +'%Y-%m-%d %H:%M:%S')
CURRENT_DATE=$(date +%s)

cores=$(( $(nproc) + 1 ))

if curl --help | grep progress-bar >/dev/null 2>&1; then
    CURL_BAR="--progress-bar";
fi

# Toolchain cache repository (assets: toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst)
TOOLCHAIN_CACHE_REPO=${TOOLCHAIN_CACHE_REPO:-MinimaxFlora/openwrt_caches}
TOOLCHAIN_CACHE_TAG=${TOOLCHAIN_CACHE_TAG:-openwrt-25.12}

#####################################
#  Device / platform             #
#####################################
# New device: add zerowrt/25-config-musl-<device>, add a branch in the case below, and add it to
#           the device options in build-release.yml
SUPPORTED_BOARDS="x86_64"

usage() {
    echo -e "\n${RED_COLOR}Building type not specified or unsupported board: '$device'.${RES}\n"
    echo -e "Usage:\n"
    for board in $SUPPORTED_BOARDS; do
        echo -e "$board releases: ${GREEN_COLOR}bash build.sh release $board${RES}"
        echo -e "$board snapshots: ${GREEN_COLOR}bash build.sh snapshot-25.12 $board${RES}"
    done
    echo
}

device="${2:-x86_64}"
if [ -z "$1" ] || ! echo "$SUPPORTED_BOARDS" | grep -qw "$device"; then
    usage
    exit 1
fi

case "$device" in
    x86_64)
        platform="x86_64"
        target_dir="x86/64"
        toolchain_arch="x86_64"
        config_file="25-config-musl-x86"
        ;;
    *)
        echo -e "${RED_COLOR}Unsupported platform: $device${RES}"
        exit 1
        ;;
esac
export platform target_dir toolchain_arch device

# Mirror probe: fall back to raw.githubusercontent.com when it is unreachable
if ! curl -fsIL --connect-timeout 10 --max-time 20 "$mirror/zerowrt/25-config-common" >/dev/null 2>&1; then
    echo -e "${YELLOW_COLOR}mirror unreachable: $mirror${RES}"
    echo -e "${YELLOW_COLOR}fallback to: $default_mirror${RES}"
    mirror="$default_mirror"
fi
export mirror

#####################################
#  Source branch / version       #
#####################################
if [ "$1" = "snapshot-25.12" ]; then
    export branch=openwrt-25.12
    export version=snapshot-25.12
elif [ "$1" = "release" ]; then
    if ! latest_tag=$(curl -fsS "$mirror/tags/v25"); then
        echo -e "${RED_COLOR}Cannot read $mirror/tags/v25${RES}"
        exit 1
    fi
    latest_tag="${latest_tag//[[:space:]]/}"
    [ -n "$latest_tag" ] || { echo -e "${RED_COLOR}Empty tags/v25${RES}"; exit 1; }
    export branch="v${latest_tag}"
    export version=release
else
    echo -e "${RED_COLOR}Unknown version: '$1' (expected: release | snapshot-25.12)${RES}"
    exit 1
fi

#####################################
#  gcc version: 14 / 15 / 16     #
#####################################
# 25.12 ships gcc 14/15, gcc 16 comes from 0013-toolchain-gcc-add-support-for-GCC-16.patch
if [ -n "$USE_GCC14" ]; then
    requested_gcc=14
elif [ -n "$USE_GCC15" ]; then
    requested_gcc=15
elif [ -n "$USE_GCC16" ]; then
    requested_gcc=16
fi
gcc_version="${ZEROWRT_GCC_VERSION:-${requested_gcc:-15}}"

case "$gcc_version" in
    14|15|16) ;;
    *)
        echo -e "${RED_COLOR}Unsupported gcc version: '$gcc_version' (expected: 14, 15, 16)${RES}"
        exit 1
        ;;
esac

unset USE_GCC14 USE_GCC15 USE_GCC16
export "USE_GCC${gcc_version}=y"
export gcc_version

[ -n "$LAN" ] && export LAN=$LAN || export LAN=10.0.0.1

# build.sh flags
export \
    ENABLE_BPF=$ENABLE_BPF \
    ENABLE_DPDK=$ENABLE_DPDK \
    ENABLE_GLIBC=$ENABLE_GLIBC \
    ENABLE_LRNG=$ENABLE_LRNG \
    ENABLE_OTA=$ENABLE_OTA \
    KERNEL_CLANG_LTO=$KERNEL_CLANG_LTO \
    ROOT_PASSWORD=$ROOT_PASSWORD \
    BUILD_FAST=$BUILD_FAST \
    BUILD_TOOLCHAIN=$BUILD_TOOLCHAIN

# Print version
echo -e "\r\n${GREEN_COLOR}Building $branch${RES}\r\n"
echo -e "${GREEN_COLOR}Model: $device (target: $target_dir)${RES}"
echo -e "${GREEN_COLOR}Date: $CURRENT_DATE${RES}"
echo -e "${GREEN_COLOR}SCRIPT_URL:${RES} ${BLUE_COLOR}$mirror${RES}"
echo -e "${GREEN_COLOR}GCC VERSION: $gcc_version${RES}"

print_status() {
    local name="$1"
    local value="$2"
    local true_color="${3:-$GREEN_COLOR}"
    local false_color="${4:-$YELLOW_COLOR}"
    local newline="${5:-}"

    if [ "$value" = "y" ]; then
        echo -e "${GREEN_COLOR}${name}:${RES} ${true_color}true${RES}${newline}"
    else
        echo -e "${GREEN_COLOR}${name}:${RES} ${false_color}false${RES}${newline}"
    fi
}

echo -e "${GREEN_COLOR}LAN:${RES} $LAN"

[ -n "$ROOT_PASSWORD" ] \
    && echo -e "${GREEN_COLOR}Default Password:${RES} ${BLUE_COLOR}$ROOT_PASSWORD${RES}" \
    || echo -e "${GREEN_COLOR}Default Password:${RES} (${YELLOW_COLOR}No password${RES})"

[ "$ENABLE_GLIBC" = "y" ] \
    && echo -e "${GREEN_COLOR}Standard C Library:${RES} ${BLUE_COLOR}glibc${RES}" \
    || echo -e "${GREEN_COLOR}Standard C Library:${RES} ${BLUE_COLOR}musl${RES}"

print_status "ENABLE_OTA"     "$ENABLE_OTA"
print_status "ENABLE_DPDK"    "$ENABLE_DPDK"
print_status "ENABLE_MOLD"    "$ENABLE_MOLD"
print_status "ENABLE_BPF"     "$ENABLE_BPF"  "$GREEN_COLOR" "$RED_COLOR"
print_status "ENABLE_LTO"     "$ENABLE_LTO"  "$GREEN_COLOR" "$RED_COLOR"
print_status "ENABLE_LRNG"    "$ENABLE_LRNG" "$GREEN_COLOR" "$RED_COLOR"
print_status "ENABLE_UPX"     "$ENABLE_UPX"
print_status "ENABLE_CCACHE"  "$ENABLE_CCACHE"
print_status "KERNEL_CLANG_LTO" "$KERNEL_CLANG_LTO" "$GREEN_COLOR" "$YELLOW_COLOR"
print_status "BUILD_FAST"     "$BUILD_FAST"
print_status "BUILD_TOOLCHAIN" "$BUILD_TOOLCHAIN" "$GREEN_COLOR" "$YELLOW_COLOR" "\n"

rm -rf openwrt

[ "$(whoami)" = "runner" ] && group "source code"
if ! git clone --depth=1 -b "$branch" https://github.com/openwrt/openwrt openwrt; then
    echo -e "${RED_COLOR}Failed to download source code${RES}"
    exit 1
fi
[ "$(whoami)" = "runner" ] && endgroup

if [ ! -d openwrt ]; then
    echo -e "${RED_COLOR}Failed to download source code${RES}"
    exit 1
fi
cd openwrt || exit 1

# apk signing keys: rules.mk reads private/public-key.pem from the source tree root
# public-key.pem ships in the firmware through package/base-files, at /etc/apk/keys/
if curl -fsS "$mirror/zerowrt/patch/key.tar.gz" -o key.tar.gz; then
    tar zxf key.tar.gz && rm -f key.tar.gz
    echo -e "${GREEN_COLOR}apk keys:${RES} $(ls -1 private-key.pem public-key.pem kmod-sign 2>/dev/null | tr '\n' ' ')"
else
    rm -f key.tar.gz
    echo -e "${YELLOW_COLOR}key.tar.gz not found, packages.adb will not be signed${RES}"
fi

# kernel version (for the build summary)
kernel_patch=$(awk -F' = ' '/^LINUX_VERSION-6\.12/ {print $2; exit}' target/linux/generic/kernel-6.12 2>/dev/null || true)
kernel_version="6.12${kernel_patch}"
echo -e "${GREEN_COLOR}Kernel: ${kernel_version}${RES}"

# Tags / version marker
if [ "$1" = "release" ]; then
    git describe --abbrev=0 --tags > version.txt
else
    git branch | awk '{print $2}' > version.txt
fi

# Feeds mirror: release pins to the commit in the tag, snapshot follows the branch
feed_pin() {
    local pin
    pin=$(grep -E "^src-git $1 " feeds.conf.default | awk -F'^' '{print $2}')
    if [ -n "$pin" ]; then
        echo "^$pin"
    else
        echo ";$branch"
    fi
}

if [ "$1" = "release" ]; then
    packages="$(feed_pin packages)"
    luci="$(feed_pin luci)"
    routing="$(feed_pin routing)"
    telephony="$(feed_pin telephony)"
    video="$(feed_pin video)"
else
    packages=";$branch"
    luci=";$branch"
    routing=";$branch"
    telephony=";$branch"
    video=";$branch"
fi

cat > feeds.conf <<EOF
src-git packages https://github.com/openwrt/packages.git$packages
src-git luci https://github.com/openwrt/luci.git$luci
src-git routing https://github.com/openwrt/routing.git$routing
src-git telephony https://github.com/openwrt/telephony.git$telephony
src-git video https://github.com/openwrt/video.git$video
EOF

[ "$(whoami)" = "runner" ] && group "feeds update -a"
if ! ./scripts/feeds update -a; then
    echo -e "${RED_COLOR}feeds update -a failed${RES}"
    exit 1
fi
[ "$(whoami)" = "runner" ] && endgroup

[ "$(whoami)" = "runner" ] && group "feeds install -a"
if ! ./scripts/feeds install -a; then
    echo -e "${RED_COLOR}feeds install -a failed${RES}"
    exit 1
fi
[ "$(whoami)" = "runner" ] && endgroup

# loader dl
if [ -f ../dl.gz ]; then
    tar xf ../dl.gz -C .
fi

echo -e "\n${GREEN_COLOR}Patching ...${RES}\n"

# scripts - all from $mirror/zerowrt/scripts/, mirroring the repo layout
scripts=(
  00-prepare_base.sh
  01-prepare_base-mainline.sh
  02-prepare_package.sh
  05-fix-source.sh
)
for script in "${scripts[@]}"; do
  curl -fsS -o "$script" "$mirror/zerowrt/scripts/$script" || {
    echo -e "${RED_COLOR}Failed to download $script${RES}"
    exit 1
  }
done
# Optional custom script, the build works without it
curl -fsS -o 10-custom.sh "$mirror/zerowrt/scripts/10-custom.sh" \
    || echo -e "${YELLOW_COLOR}10-custom.sh not found, skip${RES}"
chmod 0755 ./*.sh

[ "$(whoami)" = "runner" ] && group "patching openwrt"
for script in 00-prepare_base.sh 01-prepare_base-mainline.sh 02-prepare_package.sh 05-fix-source.sh; do
    echo -e "${GREEN_COLOR}==> $script${RES}"
    if ! bash "$script"; then
        echo -e "${RED_COLOR}$script failed${RES}"
        exit 1
    fi
done
if [ -f 10-custom.sh ]; then
    echo -e "${GREEN_COLOR}==> 10-custom.sh${RES}"
    bash 10-custom.sh || { echo -e "${RED_COLOR}10-custom.sh failed${RES}"; exit 1; }
fi
find feeds -type f -name "*.orig" -exec rm -f {} \;
[ "$(whoami)" = "runner" ] && endgroup

rm -f 0*-*.sh 10-custom.sh

# Load device Config
if ! curl -fsS "$mirror/zerowrt/$config_file" -o .config; then
    echo -e "${RED_COLOR}Failed to download zerowrt/$config_file${RES}"
    exit 1
fi

# config-common
curl -fsS "$mirror/zerowrt/25-config-common" >> .config || {
    echo -e "${RED_COLOR}Failed to download zerowrt/25-config-common${RES}"
    exit 1
}

# ota
if [ "$ENABLE_OTA" = "y" ] && [ "$version" = "release" ]; then
    grep -q '^CONFIG_PACKAGE_luci-app-ota=y' .config || echo 'CONFIG_PACKAGE_luci-app-ota=y' >> .config
fi

# apk signing: packages.adb is signed only when private-key.pem (unpacked from key.tar.gz) exists
if [ -f private-key.pem ]; then
    echo 'CONFIG_SIGNED_PACKAGES=y' >> .config
fi

# Distro identity: IMG_PREFIX = <lowercase VERSION_DIST>-<version>-<board>-<subtarget>
# A repeated assignment makes kconfig keep the old OpenWrt value, so delete first, then append
sed -i '/^CONFIG_VERSION_DIST=/d;/^CONFIG_VERSION_MANUFACTURER=/d' .config
echo 'CONFIG_VERSION_DIST="ZeroWrt"' >> .config
echo 'CONFIG_VERSION_MANUFACTURER="ZeroWrt"' >> .config

# bpf
curl -fsS "$mirror/zerowrt/generic/config-bpf" >> .config || {
    echo -e "${RED_COLOR}Failed to download zerowrt/generic/config-bpf${RES}"
    exit 1
}
[ "$ENABLE_BPF" != "y" ] && sed -i '/KERNEL_DEBUG_INFO\|KERNEL_MODULE_ALLOW_BTF/d' .config

# LTO
export ENABLE_LTO=$ENABLE_LTO
if [ "$ENABLE_LTO" = "y" ]; then
    curl -fsS "$mirror/zerowrt/generic/config-lto" >> .config || {
        echo -e "${RED_COLOR}Failed to download zerowrt/generic/config-lto${RES}"
        exit 1
    }
fi

# glibc
if [ "$ENABLE_GLIBC" = "y" ]; then
    curl -fsS "$mirror/zerowrt/generic/config-glibc" >> .config || {
        echo -e "${RED_COLOR}Failed to download zerowrt/generic/config-glibc${RES}"
        exit 1
    }
    # These packages are unneeded or unsupported under glibc
    sed -i '/NaiveProxy/d' .config
fi

# DPDK
if [ "$ENABLE_DPDK" = "y" ]; then
    curl -fsS "$mirror/zerowrt/generic/config-dpdk" >> .config || {
        echo -e "${RED_COLOR}Failed to download zerowrt/generic/config-dpdk${RES}"
        exit 1
    }
fi

# UPX
# Needs generic-25.12 patches 0001/0002; upx_list.txt in the root drives binary compression
if [ "$ENABLE_UPX" = "y" ]; then
    curl -fsS "$mirror/zerowrt/generic/upx_list.txt" -o upx_list.txt || {
        echo -e "${RED_COLOR}Failed to download zerowrt/generic/upx_list.txt${RES}"
        exit 1
    }
fi

# mold
if [ "$ENABLE_MOLD" = "y" ]; then
    curl -fsS "$mirror/zerowrt/generic/config-mold" >> .config || echo 'CONFIG_USE_MOLD=y' >> .config
fi

# kernel - CLANG (generic-25.12/0005 provides CONFIG_KERNEL_CC and the LLVM make flags)
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    echo -e "\n# Kernel - CLANG" >> .config
    if [ "$ENABLE_CCACHE" = "y" ]; then
        echo 'CONFIG_KERNEL_CC="ccache clang"' >> .config
    else
        echo 'CONFIG_KERNEL_CC="clang"' >> .config
    fi
    # The gcc-only -falign-functions=32 fails under clang
    echo 'CONFIG_EXTRA_OPTIMIZATION=""' >> .config
    # kselftests-bpf does not build under clang
    echo '# CONFIG_PACKAGE_kselftests-bpf is not set' >> .config
    command -v clang >/dev/null 2>&1 || echo -e "${YELLOW_COLOR}WARNING: clang not found, kernel would fail to build${RES}"
fi

# kernel - LRNG: the Kernel/Configure hook in generic-25.12/0006 writes CONFIG_LRNG* into the kernel config
if [ "$ENABLE_LRNG" = "y" ]; then
    echo -e "\n# Kernel - LRNG" >> .config
    echo "CONFIG_KERNEL_LRNG=y" >> .config
    echo "# CONFIG_PACKAGE_urandom-seed is not set" >> .config
    echo "# CONFIG_PACKAGE_urngd is not set" >> .config
fi

# kernel - BBRv3: 01-prepare_base-mainline.sh always applies the patches, here we only select the kmod
grep -q '^CONFIG_PACKAGE_kmod-tcp-bbr=y' .config || echo 'CONFIG_PACKAGE_kmod-tcp-bbr=y' >> .config

# gcc config
echo -e "\n# gcc ${gcc_version}" >> .config
echo -e "CONFIG_DEVEL=y" >> .config
echo -e "CONFIG_TOOLCHAINOPTS=y" >> .config
echo -e "CONFIG_GCC_USE_VERSION_${gcc_version}=y\n" >> .config

# uhttpd
[ "$ENABLE_UHTTPD" = "y" ] && sed -i '/nginx/d' .config && echo 'CONFIG_PACKAGE_ariang=y' >> .config

# not all kmod
[ "$NO_KMOD" = "y" ] && sed -i '/CONFIG_ALL_KMODS=y/d; /CONFIG_ALL_NONSHARED=y/d' .config

# ccache
if [ "$ENABLE_CCACHE" = "y" ]; then    echo "CONFIG_CCACHE=y" >> .config
    [ "$(whoami)" = "runner" ] && echo "CONFIG_CCACHE_DIR=\"/builder/.ccache\"" >> .config
    tools_suffix="_ccache"
fi

# Toolchain Cache: with BUILD_FAST=y download the prebuilt toolchain, fall back to a full build on failure
if [ "$BUILD_FAST" = "y" ]; then
    [ "$ENABLE_GLIBC" = "y" ] && LIBC=glibc || LIBC=musl
    TOOLCHAIN_URL=${ZEROWRT_TOOLCHAIN_URL:-https://github.com/${TOOLCHAIN_CACHE_REPO}/releases/download/${TOOLCHAIN_CACHE_TAG}}
    toolchain_file="toolchain_${LIBC}_${toolchain_arch}_gcc-${gcc_version}${tools_suffix}.tar.zst"

    echo -e "\n${GREEN_COLOR}Download Toolchain ...${RES}"
    echo -e "${GREEN_COLOR}URL:${RES} ${BLUE_COLOR}${TOOLCHAIN_URL}/${toolchain_file}${RES}"

    if curl -fL --retry 3 --connect-timeout 20 "$TOOLCHAIN_URL/$toolchain_file" -o toolchain.tar.zst $CURL_BAR; then
        echo -e "${GREEN_COLOR}Process Toolchain ...${RES}"
        if tar -I "zstd" -xf toolchain.tar.zst; then
            rm -f toolchain.tar.zst
            mkdir -p bin
            find ./staging_dir/ -name '*' -exec touch {} \; >/dev/null 2>&1 || true
            find ./tmp/ -name '*' -exec touch {} \; >/dev/null 2>&1 || true
            echo -e "${GREEN_COLOR}Toolchain restored: $toolchain_file${RES}"
        else
            echo -e "${YELLOW_COLOR}Corrupt toolchain archive, discarding it${RES}"
            rm -f toolchain.tar.zst
            rm -rf build_dir staging_dir tmp
            echo -e "${YELLOW_COLOR}Continue with a full (slow) build.${RES}"
        fi
    else
        rm -f toolchain.tar.zst
        echo -e "${YELLOW_COLOR}Toolchain cache not found: $toolchain_file${RES}"
        echo -e "${YELLOW_COLOR}Continue with a full (slow) build.${RES}"
    fi
fi

# init openwrt config
rm -rf tmp/*
if [ "$BUILD" = "n" ]; then
    exit 0
else
    if ! make defconfig; then
        echo -e "${RED_COLOR}make defconfig failed${RES}"
        exit 1
    fi
fi

[ -s .config ] || { echo -e "${RED_COLOR}Empty .config${RES}"; exit 1; }

# Confirm that kconfig really selected the requested gcc version
if ! grep -q "^CONFIG_GCC_USE_VERSION_${gcc_version}=y" .config; then
    echo -e "\n${RED_COLOR}gcc ${gcc_version} is not available in this source tree.${RES}"
    if [ "$gcc_version" = "16" ]; then
        echo -e "${YELLOW_COLOR}gcc 16 needs zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch (applied by 00-prepare_base.sh)${RES}"
    fi
    exit 1
fi

# OTA metadata: written to /etc/ota/build.json, with a copy left for the ota.json generator script
if [ "$ENABLE_OTA" = "y" ]; then
    ota_tool="package/new/luci-app-ota/tools/embed_ota_meta.py"
    if [ -f "$ota_tool" ]; then
        python3 "$ota_tool" \
            --tree . \
            --device "$device" \
            --target "$target_dir" \
            --version "$(date +%Y%m%d)" \
            --build-date "$CURRENT_DATE" \
            --dist-name ZeroWrt \
            --api-url "${OTA_INDEX_URL:-https://ota.tatalvpai.vip/ota.json}" \
            --emit "$PWD/ota-meta.json" || true
    else
        echo -e "${YELLOW_COLOR}embed_ota_meta.py not found, skip OTA metadata${RES}"
    fi
fi

# Compile
if [ "$BUILD_TOOLCHAIN" = "y" ]; then
    echo -e "\r\n${GREEN_COLOR}Building Toolchain ...${RES}\r\n"
    make -j$cores toolchain/compile || make -j$cores toolchain/compile V=s || exit 1
    mkdir -p toolchain-cache
    [ "$ENABLE_GLIBC" = "y" ] && LIBC=glibc || LIBC=musl
    cache_file="toolchain-cache/toolchain_${LIBC}_${toolchain_arch}_gcc-${gcc_version}${tools_suffix}.tar.zst"
    if ! tar -I "zstd -19 -T$(nproc --all)" -cf "$cache_file" ./{build_dir,dl,staging_dir,tmp}; then
        echo -e "${RED_COLOR}Failed to create $cache_file${RES}"
        exit 1
    fi
    echo -e "${GREEN_COLOR}Toolchain cache:${RES} $cache_file ($(du -h "$cache_file" | awk '{print $1}'))"
    echo -e "\n${GREEN_COLOR} Build success! ${RES}"
    exit 0
else
    # With ZEROWRT_ONLY_PACKAGE=package/feeds/packages/xxx build only that package (to verify one package in CI)
    if [ -n "${ZEROWRT_ONLY_PACKAGE:-}" ]; then
        echo -e "\r\n${GREEN_COLOR}Building only: $ZEROWRT_ONLY_PACKAGE${RES}\r\n"
        # Make sure host tools and toolchain are ready; a single-package target does not build tools/toolchain
        make -j$cores tools/install || make -j$cores tools/install V=s || exit 1
        make -j$cores toolchain/install || make -j$cores toolchain/install V=s || exit 1
        # kmod needs the kernel configured and built (.config / Module.symvers), otherwise it reports
        #   No rule to make target '.../linux-6.12.x/.config'
        make -j$cores target/linux/prepare || make -j$cores target/linux/prepare V=s || exit 1
        make -j$cores target/linux/compile || make -j$cores target/linux/compile V=s || exit 1
        set +e
        make -j$cores "$ZEROWRT_ONLY_PACKAGE/compile" V=s 2>&1 | tee /tmp/zw-only.log
        only_rc=${PIPESTATUS[0]}
        set -e
        echo -e "\r\n${GREEN_COLOR}---- log tail ----${RES}"
        tail -n 60 /tmp/zw-only.log
        echo -e "\r\n${GREEN_COLOR}---- built files ----${RES}"
        find build_dir -name '*.ko' -newermt '-2 hours' 2>/dev/null | head -20
        if [ "$only_rc" = "0" ]; then
            echo -e "\r\n${GREEN_COLOR} Build success! ${RES}"
        else
            echo -e "\r\n${RED_COLOR}package build failed${RES}"
        fi
        exit "$only_rc"
    fi

    echo -e "\r\n${GREEN_COLOR}Building OpenWrt ...${RES}\r\n"
    # Refresh only the build date we write, keep OPENWRT_BUILD_DATE (%B) from the upstream os-release
    if [ -f package/base-files/files/usr/lib/os-release ]; then
        sed -i '/^BUILD_DATE=/d' package/base-files/files/usr/lib/os-release
        sed -i "/^BUILD_ID=/aBUILD_DATE=\"$CURRENT_DATE\"" package/base-files/files/usr/lib/os-release
    fi
    set +e
    yes "" | make -j$cores IGNORE_ERRORS="n m" 2>&1 | tee /tmp/zw-build.log
    make_rc=${PIPESTATUS[1]}
    set -e
    if [ "$make_rc" != "0" ]; then
        echo -e "${RED_COLOR}make failed${RES}"
        diag_failed_pkgs_from_log
        dump_package_logs
        exit 1
    fi
fi

diag_failed_pkgs_from_log
dump_package_logs

# Compile time
endtime=$(date +'%Y-%m-%d %H:%M:%S')
start_seconds=$(date --date="$starttime" +%s)
end_seconds=$(date --date="$endtime" +%s)
SEC=$((end_seconds - start_seconds))

if compgen -G "bin/targets/*/*/sha256sums" >/dev/null; then
    echo -e "${GREEN_COLOR} Build success! ${RES}"
    echo -e " Build time: $(( SEC / 3600 ))h,$(( (SEC % 3600) / 60 ))m,$(( (SEC % 3600) % 60 ))s"
else
    echo -e "\n${RED_COLOR} Build error... ${RES}"
    echo -e " Build time: $(( SEC / 3600 ))h,$(( (SEC % 3600) / 60 ))m,$(( (SEC % 3600) % 60 ))s"
    echo
    exit 1
fi

# Copy the OTA metadata into the firmware directory for gen_ota_index.py
if [ -f ota-meta.json ] && [ -d "bin/targets/$target_dir" ]; then
    cp -f ota-meta.json "bin/targets/$target_dir/ota-meta.json"
fi

# ---------------------------------------------------------------------------
# kmods packaging: directory name = <kernel version>~<vermagic>-r1 (must match the kernel package version)
# The directory gained rtl88xx firmware packages, the old index is stale, so rebuild packages.adb with kmod-sign
# ---------------------------------------------------------------------------
if [ "${NO_KMOD:-}" != "y" ] && [ -d bin/targets/x86/64/packages ] && [ -f private-key.pem ]; then
    kmod_hash=$(grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}')
    kmodpkg_name="${kernel_version}~${kmod_hash}-r1"
    # Archive names must not contain "~": GitHub renames it to "." when uploading release assets, so the next build
    # cannot find an asset with the same name to overwrite and the upload fails with already_exists
    kmod_archive="x86_64-${kernel_version}-${kmod_hash}-r1.tar.gz"
    echo -e "${GREEN_COLOR}kmods:${RES} $kmodpkg_name"

    rm -rf "$kmodpkg_name"
    cp -a bin/targets/x86/64/packages "$kmodpkg_name"
    rm -f "$kmodpkg_name"/Packages*
    for f in bin/packages/x86_64/base/rtl88*a-firmware*.apk; do
        [ -e "$f" ] && cp -a "$f" "$kmodpkg_name"/ 2>/dev/null || true
    done

    if bash kmod-sign "$kmodpkg_name"; then
        tar zcf "$kmod_archive" "$kmodpkg_name"
        echo -e "${GREEN_COLOR}kmods archive:${RES} $kmod_archive ($(du -h "$kmod_archive" | cut -f1))"
    else
        echo -e "${RED_COLOR}kmod-sign failed, skip kmods archive${RES}"
    fi
    rm -rf "$kmodpkg_name"
else
    echo -e "${YELLOW_COLOR}kmods: skipped (NO_KMOD=$NO_KMOD)${RES}"
fi

exit 0
