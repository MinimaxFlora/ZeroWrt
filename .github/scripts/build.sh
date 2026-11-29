#!/bin/bash -e
export RED_COLOR='\e[1;31m'
export GREEN_COLOR='\e[1;32m'
export YELLOW_COLOR='\e[1;33m'
export BLUE_COLOR='\e[1;34m'
export PINK_COLOR='\e[1;35m'
export SHAN='\e[1;33;5m'
export RES='\e[0m'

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

# script url
export mirror=http://127.0.0.1:8080

# Check root
if [ "$(id -u)" = "0" ]; then
    export FORCE_UNSAFE_CONFIGURE=1 FORCE=1
fi

# Start time
starttime=`date +'%Y-%m-%d %H:%M:%S'`
CURRENT_DATE=$(date +%s)

# Cpus
cores=`expr $(nproc) + 1`

# $CURL_BAR
if curl --help | grep progress-bar >/dev/null 2>&1; then
    CURL_BAR="--progress-bar";
fi

SUPPORTED_BOARDS="nanopi-r2s nanopi-r3s nanopi-r4s nanopi-r5c nanopi-r5s nanopi-r6c nanopi-r6s nanopi-r76s x86_64"

if [ -z "$2" ] || ! echo "$SUPPORTED_BOARDS" | grep -qw "$2"; then
    echo -e "\n${RED_COLOR}Building type not specified or unsupported board: '$2'.${RES}\n"
    echo -e "Usage:\n"

    for board in $SUPPORTED_BOARDS; do
        echo -e "$board releases: ${GREEN_COLOR}bash build.sh release $board${RES}"
        echo -e "$board snapshots: ${GREEN_COLOR}bash build.sh snapshot-25.12 $board${RES}"
    done

    echo
    exit 1
fi

# Source branch
if [ "$1" = "snapshot-25.12" ]; then
    export branch=openwrt-25.12
    export version=snapshot-25.12
elif [ "$1" = "release" ]; then
    latest_release="v$(curl -s "$mirror/tags/v25")"
    export branch=$latest_release
    export version=release
fi

# lan
[ -n "$LAN" ] && export LAN=$LAN || export LAN=10.0.0.1

# Platform
case "$2" in
    nanopi-r2s)
        platform="rk3328"
        toolchain_arch="aarch64_generic"
        ;;
    nanopi-r3s)
        platform="rk3566"
        toolchain_arch="aarch64_generic"
        ;;
    nanopi-r4s)
        platform="rk3399"
        toolchain_arch="aarch64_generic"
        ;;
    nanopi-r5c|nanopi-r5s)
        platform="rk3568"
        toolchain_arch="aarch64_generic"
        ;;
    nanopi-r6c|nanopi-r6s)
        platform="rk3588"
        toolchain_arch="aarch64_generic"
        ;;
    nanopi-r76s)
        platform="rk3576"
        toolchain_arch="aarch64_generic"
        ;;
    x86_64)
        platform="x86_64"
        toolchain_arch="x86_64"
        ;;
esac

export platform toolchain_arch

# build.sh flags
export \
    ENABLE_BPF=$ENABLE_BPF \
    ENABLE_DPDK=$ENABLE_DPDK \
    ENABLE_LRNG=$ENABLE_LRNG \
    ROOT_PASSWORD=$ROOT_PASSWORD

# Print version
echo -e "\r\n${GREEN_COLOR}Building $branch${RES}\r\n"

case "$platform" in
    x86_64)
        echo -e "${GREEN_COLOR}Model: x86_64${RES}"
        ;;
    rk3328)
        echo -e "${GREEN_COLOR}Model: nanopi-r2s${RES}"
        [ "$1" = "release" ] && model="nanopi-r2s"
        ;;
    rk3566)
        echo -e "${GREEN_COLOR}Model: nanopi-r3s${RES}"
        [ "$1" = "release" ] && model="nanopi-r3s"
        ;;
    rk3399)
        echo -e "${GREEN_COLOR}Model: nanopi-r4s${RES}"
        [ "$1" = "release" ] && model="nanopi-r4s"
        ;;
    rk3568)
        echo -e "${GREEN_COLOR}Model: nanopi-r5s/r5c${RES}"
        [ "$1" = "release" ] && model="nanopi-r5s"
        ;;
    rk3576)
        echo -e "${GREEN_COLOR}Model: nanopi-r76s${RES}"
        [ "$1" = "release" ] && model="nanopi-r76s"
        ;;
    rk3588)
        echo -e "${GREEN_COLOR}Model: nanopi-r6s/r6c${RES}"
        [ "$1" = "release" ] && model="nanopi-r6s"
        ;;
    *)
        echo -e "${RED_COLOR}Unsupported platform: $platform${RES}"
        exit 1
        ;;
esac

# Print build options
get_kernel_version=$(curl -s "$mirror/target/linux/generic/kernel-6.12")
kmod_hash=$(echo -e "$get_kernel_version" | awk -F'HASH-' '{print $2}' | awk '{print $1}' | tail -1 | md5sum | awk '{print $1}')
kmodpkg_name=$(echo "$get_kernel_version" | awk -F'HASH-' '{print $2}' | awk '{print $1}')~$(echo "$kmod_hash")-r1

echo -e "${GREEN_COLOR}Kernel: $kmodpkg_name ${RES}"
echo -e "${GREEN_COLOR}Date: $CURRENT_DATE${RES}\r\n"
echo -e "${GREEN_COLOR}SCRIPT_URL:${RES} ${BLUE_COLOR}$mirror${RES}\r\n"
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

[ -n "$LAN" ] && echo -e "${GREEN_COLOR}LAN:${RES} $LAN" || echo -e "${GREEN_COLOR}LAN:${RES} 10.0.0.1"

[ -n "$ROOT_PASSWORD" ] \
    && echo -e "${GREEN_COLOR}Default Password:${RES} ${BLUE_COLOR}$ROOT_PASSWORD${RES}" \
    || echo -e "${GREEN_COLOR}Default Password:${RES} (${YELLOW_COLOR}No password${RES})"

[ "$ENABLE_GLIBC" = "y" ] \
    && echo -e "${GREEN_COLOR}Standard C Library:${RES} ${BLUE_COLOR}glibc${RES}" \
    || echo -e "${GREEN_COLOR}Standard C Library:${RES} ${BLUE_COLOR}musl${RES}"

print_status "ENABLE_OTA"  "$ENABLE_OTA"
print_status "ENABLE_DPDK" "$ENABLE_DPDK"
print_status "ENABLE_MOLD" "$ENABLE_MOLD"
print_status "ENABLE_BPF"  "$ENABLE_BPF"  "$GREEN_COLOR" "$RED_COLOR"
print_status "ENABLE_LTO"  "$ENABLE_LTO"  "$GREEN_COLOR" "$RED_COLOR"
print_status "ENABLE_LRNG" "$ENABLE_LRNG" "$GREEN_COLOR" "$RED_COLOR"
print_status "BUILD_FAST"  "$BUILD_FAST"

# clean old files
rm -rf openwrt

# openwrt - releases
[ "$(whoami)" = "runner" ] && group "source code"
git clone --depth=1 -b $branch https://github.com/openwrt/openwrt
[ "$(whoami)" = "runner" ] && endgroup

if [ -d openwrt ]; then
    cd openwrt
    curl -Os $mirror/zerowrt/patch/key2.tar.gz && tar zxf key.tar.gz && rm -f key.tar.gz
else
    echo -e "${RED_COLOR}Failed to download source code${RES}"
    exit 1
fi

# Tags
if [ "$1" = "release" ]; then
    git describe --abbrev=0 --tags > version.txt
else
    git branch | awk '{print $2}' > version.txt
fi

# Feeds mirror
if [ "$1" = "release" ]; then
    packages="^$(grep packages feeds.conf.default | awk -F^ '{print $2}')"
    luci="^$(grep luci feeds.conf.default | awk -F^ '{print $2}')"
    routing="^$(grep routing feeds.conf.default | awk -F^ '{print $2}')"
    telephony="^$(grep telephony feeds.conf.default | awk -F^ '{print $2}')"
else
    packages=";$branch"
    luci=";$branch"
    routing=";$branch"
    telephony=";$branch"
fi

cat > feeds.conf <<EOF
src-git packages https://github.com/openwrt/packages.git$packages
src-git luci https://github.com/openwrt/luci.git$luci
src-git routing https://github.com/openwrt/routing.git$routing
src-git telephony https://github.com/openwrt/telephony.git$telephony
EOF

# Init feeds
[ "$(whoami)" = "runner" ] && group "feeds update -a"
./scripts/feeds update -a
[ "$(whoami)" = "runner" ] && endgroup

[ "$(whoami)" = "runner" ] && group "feeds install -a"
./scripts/feeds install -a
[ "$(whoami)" = "runner" ] && endgroup

# loader dl
if [ -f ../dl.gz ]; then
    tar xf ../dl.gz -C .
fi

echo -e "\n${GREEN_COLOR}Patching ...${RES}\n"

# scripts
scripts=(
  00-prepare_base.sh
  01-prepare_base-mainline.sh
  02-prepare_package.sh
  10-custom.sh
)
for script in "${scripts[@]}"; do
  curl -sO "$mirror/.github/scripts/$script"
done
chmod 0755 *sh
[ "$(whoami)" = "runner" ] && group "patching openwrt"
bash 00-prepare_base.sh
bash 01-prepare_base-mainline.sh
bash 02-prepare_package.sh
bash 10-custom.sh
find feeds -type f -name "*.orig" -exec rm -f {} \;
[ "$(whoami)" = "runner" ] && endgroup

rm -f 0*-*.sh 10-custom.sh

# Load devices Config
if [ "$platform" = "x86_64" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-x86" > .config
elif [ "$platform" = "rk3328" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-r2s" > .config
elif [ "$platform" = "rk3566" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-r3s" > .config
elif [ "$platform" = "rk3568" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-r5s" > .config
elif [ "$platform" = "rk3576" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-r76s" > .config
elif [ "$platform" = "rk3588" ]; then
    curl -s "$mirror/zerowrt/25-config-musl-r6s" > .config
else
    curl -s "$mirror/openwrt/25-config-musl-r4s" > .config
fi

# config-common
curl -s $mirror/zerowrt/25-config-common >> .config

# ota
[ "$ENABLE_OTA" = "y" ] && [ "$version" = "release" ] && echo 'CONFIG_PACKAGE_luci-app-ota=y' >> .config

# bpf
curl -s $mirror/openwrt/generic/config-bpf >> .config
[ "$ENABLE_BPF" != "y" ] && sed -i '/KERNEL_DEBUG_INFO\|KERNEL_MODULE_ALLOW_BTF/d' .config

# LTO
export ENABLE_LTO=$ENABLE_LTO
[ "$ENABLE_LTO" = "y" ] && curl -s $mirror/openwrt/generic/config-lto >> .config

# DPDK
[ "$ENABLE_DPDK" = "y" ] && {
    echo 'CONFIG_PACKAGE_dpdk-tools=y' >> .config
    echo 'CONFIG_PACKAGE_numactl=y' >> .config
}

# mold
[ "$ENABLE_MOLD" = "y" ] && echo 'CONFIG_USE_MOLD=y' >> .config

# kernel - enable LRNG
if [ "$ENABLE_LRNG" = "y" ]; then
    echo -e "\n# Kernel - LRNG" >> .config
    echo "CONFIG_KERNEL_LRNG=y" >> .config
    echo "# CONFIG_PACKAGE_urandom-seed is not set" >> .config
    echo "# CONFIG_PACKAGE_urngd is not set" >> .config
fi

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
if [ "$ENABLE_CCACHE" = "y" ]; then
    echo "CONFIG_CCACHE=y" >> .config
    [ "$(whoami)" = "runner" ] && echo "CONFIG_CCACHE_DIR=\"/builder/.ccache\"" >> .config
    [ "$(whoami)" = "sbwml" ] && echo "CONFIG_CCACHE_DIR=\"/home/sbwml/.ccache\"" >> .config
    tools_suffix="_ccache"
fi

# init openwrt config
rm -rf tmp/*
if [ "$BUILD" = "n" ]; then
    exit 0
else
    make defconfig
fi

# Compile
if [ "$BUILD_TOOLCHAIN" = "y" ]; then
    echo -e "\r\n${GREEN_COLOR}Building Toolchain ...${RES}\r\n"
    make -j$cores toolchain/compile || make -j$cores toolchain/compile V=s || exit 1
    mkdir -p toolchain-cache
    [ "$ENABLE_GLIBC" = "y" ] && LIBC=glibc || LIBC=musl
    tar -I "zstd -19 -T$(nproc --all)" -cf toolchain-cache/toolchain_${LIBC}_${toolchain_arch}_gcc-${gcc_version}${tools_suffix}.tar.zst ./{build_dir,dl,staging_dir,tmp}
    echo -e "\n${GREEN_COLOR} Build success! ${RES}"
    exit 0
else
    echo -e "\r\n${GREEN_COLOR}Building OpenWrt ...${RES}\r\n"
    sed -i "/BUILD_DATE/d" package/base-files/files/usr/lib/os-release
    sed -i "/BUILD_ID/aBUILD_DATE=\"$CURRENT_DATE\"" package/base-files/files/usr/lib/os-release
    make -j$cores IGNORE_ERRORS="n m"
fi

# Compile time
endtime=`date +'%Y-%m-%d %H:%M:%S'`
start_seconds=$(date --date="$starttime" +%s);
end_seconds=$(date --date="$endtime" +%s);
SEC=$((end_seconds-start_seconds));

if [ -f bin/targets/*/*/sha256sums ]; then
    echo -e "${GREEN_COLOR} Build success! ${RES}"
    echo -e " Build time: $(( SEC / 3600 ))h,$(( (SEC % 3600) / 60 ))m,$(( (SEC % 3600) % 60 ))s"
else
    echo -e "\n${RED_COLOR} Build error... ${RES}"
    echo -e " Build time: $(( SEC / 3600 ))h,$(( (SEC % 3600) / 60 ))m,$(( (SEC % 3600) % 60 ))s"
    echo
    exit 1
fi
