#!/bin/bash
#
# ZeroWrt build script
# ---------------------------------------------------------------------------
# 用法 / Usage
#   bash build.sh <release|snapshot-25.12> [device]
#
# 示例 / Examples
#   bash build.sh release x86_64          # 克隆最新的 v25.12.x 发布 tag
#   bash build.sh snapshot-25.12 x86_64   # 克隆 openwrt-25.12 开发分支
#
# 常用环境变量 / Environment
#   USE_GCC14=y | USE_GCC15=y | USE_GCC16=y   gcc 版本, 默认 15
#   ZEROWRT_GCC_VERSION=16  同上(优先级更高, 供工作流直接传版本号)
#   BUILD_FAST=y        下载预制工具链 (MinimaxFlora/openwrt_caches)
#   BUILD_TOOLCHAIN=y   只编译工具链, 打包到 toolchain-cache/ (供缓存仓库使用)
#   BUILD=n             只生成 .config, 不编译
#   ENABLE_LTO / ENABLE_MOLD / ENABLE_BPF / ENABLE_GLIBC / ENABLE_CCACHE / ENABLE_OTA
#   ENABLE_LRNG / ENABLE_UPX / ENABLE_DPDK / KERNEL_CLANG_LTO / NO_KMOD
#   LAN=10.0.0.1  ROOT_PASSWORD=xxx
#   ZEROWRT_MIRROR=<url>   配置与脚本的下载源, 默认 raw.githubusercontent.com
#   ZEROWRT_TOOLCHAIN_URL=<url> 工具链缓存地址, 默认 MinimaxFlora/openwrt_caches
# ---------------------------------------------------------------------------
export RED_COLOR='\e[1;31m'
export GREEN_COLOR='\e[1;32m'
export YELLOW_COLOR='\e[1;33m'
export BLUE_COLOR='\e[1;34m'
export PINK_COLOR='\e[1;35m'
export SHAN='\e[1;33;5m'
export RES='\e[0m'


# 已知容易失败的包: 用 V=s 再编一次, 把真实报错打到 CI 日志里 (失败很快, 不影响产物)
diag_failed_pkgs_from_log() {
    local p
    local log=/tmp/zw-build.log
    [ -f "$log" ] || return 0
    local plist
    plist=$(grep -oE 'ERROR: package/[^ ]+ failed to build' "$log" 2>/dev/null \
            | awk '{print $2}' | sort -u)
    [ -z "$plist" ] && { echo "  (no failed package found in log)"; return 0; }
    local p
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

# ---------------------------------------------------------------------------
# 配置/脚本的下载源
#   - GitHub Actions 里由 caddy 提供 http://127.0.0.1:8080 (仓库原始目录)
#   - 其它环境默认走 raw.githubusercontent.com, 因此本地也能直接跑
# ---------------------------------------------------------------------------
ZEROWRT_REPO=${ZEROWRT_REPO:-MinimaxFlora/ZeroWrt}
# 仓库默认分支; 工作流会用 github.repository / github.ref_name 覆盖这两个值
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

# Cpus
cores=$(( $(nproc) + 1 ))

# $CURL_BAR
if curl --help | grep progress-bar >/dev/null 2>&1; then
    CURL_BAR="--progress-bar";
fi

# Toolchain cache repository (assets: toolchain_<libc>_<arch>_gcc-<ver>[_ccache].tar.zst)
TOOLCHAIN_CACHE_REPO=${TOOLCHAIN_CACHE_REPO:-MinimaxFlora/openwrt_caches}
TOOLCHAIN_CACHE_TAG=${TOOLCHAIN_CACHE_TAG:-openwrt-25.12}

#####################################
#  设备 / 平台                       #
#####################################
# 只保留真正有配置文件的设备, 避免选中不存在的设备后编译出空配置的固件。
# 新增设备: 1) 在 zerowrt/ 下放 25-config-musl-<device>
#           2) 在下面 case 里加一行, 并把它加进 SUPPORTED_BOARDS
#           3) 在 .github/workflows/build-release.yml 的 device 选项里加一项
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
    # nanopi-r4s)   # 需要 zerowrt/25-config-musl-r4s
    #     platform="rk3399"
    #     target_dir="rockchip/armv8"
    #     toolchain_arch="aarch64_generic"
    #     config_file="25-config-musl-r4s"
    #     ;;
    *)
        echo -e "${RED_COLOR}Unsupported platform: $device${RES}"
        exit 1
        ;;
esac
export platform target_dir toolchain_arch device

# 镜像源探测: 不可用时回退到 raw.githubusercontent.com
if ! curl -fsIL --connect-timeout 10 --max-time 20 "$mirror/zerowrt/25-config-common" >/dev/null 2>&1; then
    echo -e "${YELLOW_COLOR}mirror unreachable: $mirror${RES}"
    echo -e "${YELLOW_COLOR}fallback to: $default_mirror${RES}"
    mirror="$default_mirror"
fi
export mirror

#####################################
#  源码分支 / 版本                    #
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
#  gcc 版本: 14 / 15 / 16             #
#####################################
# 25.12 自带 gcc 14/15, gcc 16 由 0013-toolchain-gcc-add-support-for-GCC-16.patch 引入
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

# lan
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

# clean old files
rm -rf openwrt

# openwrt source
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

# ---------------------------------------------------------------------------
# apk 签名密钥
#   rules.mk: BUILD_KEY_APK_SEC=$(TOPDIR)/private-key.pem / ..._PUB=$(TOPDIR)/public-key.pem
#   private-key.pem 用来给 packages.adb 签名, public-key.pem 会被 package/base-files
#   装进固件的 /etc/apk/keys/, 所以两个都必须放在源码树根目录。
# ---------------------------------------------------------------------------
if [ -n "${ZEROWRT_APK_KEY_SEC:-}" ] && [ -n "${ZEROWRT_APK_KEY_PUB:-}" ]; then
    printf '%s\n' "$ZEROWRT_APK_KEY_SEC" > private-key.pem
    printf '%s\n' "$ZEROWRT_APK_KEY_PUB" > public-key.pem
    echo -e "${GREEN_COLOR}apk keys:${RES} private-key.pem public-key.pem (from CI secrets)"
elif curl -fsS "$mirror/zerowrt/patch/key2.tar.gz" -o key2.tar.gz; then
    tar zxf key2.tar.gz && rm -f key2.tar.gz
    echo -e "${GREEN_COLOR}apk keys:${RES} $(ls -1 private-key.pem public-key.pem 2>/dev/null | tr '\n' ' ')"
else
    rm -f key2.tar.gz
    echo -e "${YELLOW_COLOR}key2.tar.gz not found, packages.adb will not be signed${RES}"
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

# Feeds mirror: release 固定到 tag 里的 commit, snapshot 跟随分支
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

# Init feeds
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

# scripts - 全部来自 $mirror/zerowrt/scripts/, 与仓库目录保持一致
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
# 可选的自定义脚本, 没有也不影响构建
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

# apk 签名: 源码树里有 private-key.pem (key2.tar.gz 解出来的) 才签 packages.adb
if [ -f private-key.pem ]; then
    echo 'CONFIG_SIGNED_PACKAGES=y' >> .config
fi

# 发行版标识: IMG_PREFIX = <VERSION_DIST 小写>-<版本>-<board>-<subtarget>
# 先删掉已有的同名项(重复赋值会让 kconfig 取到旧的 OpenWrt), 再写一次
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
    # glibc 下这些包不需要/不支持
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
# 依赖 generic-25.12 的 0001/0002 补丁; 根目录出现 upx_list.txt 就会按它压缩二进制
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

# kernel - CLANG
# 依赖 generic-25.12/0005 补丁 (它加了 CONFIG_KERNEL_CC, 并在 KERNEL_CC 含 clang 时给
# KERNEL_MAKE_FLAGS 带上 LD="ld.lld" LLVM=1 LLVM_IAS=1, 同时让 kmod 也走同一套 make flags)。
# 所以这里只需要: DEVEL (下面会写) + CONFIG_KERNEL_CC + 关掉 gcc 专属的 EXTRA_OPTIMIZATION。
if [ "$KERNEL_CLANG_LTO" = "y" ]; then
    echo -e "\n# Kernel - CLANG" >> .config
    if [ "$ENABLE_CCACHE" = "y" ]; then
        echo 'CONFIG_KERNEL_CC="ccache clang"' >> .config
    else
        echo 'CONFIG_KERNEL_CC="clang"' >> .config
    fi
    # OpenWrt 默认的 -falign-functions=32 之类是 gcc 专用, clang 会报错
    echo 'CONFIG_EXTRA_OPTIMIZATION=""' >> .config
    # kselftests-bpf 在 clang 下编不过
    echo '# CONFIG_PACKAGE_kselftests-bpf is not set' >> .config
    command -v clang >/dev/null 2>&1 || echo -e "${YELLOW_COLOR}WARNING: clang not found, kernel would fail to build${RES}"
fi

# kernel - enable LRNG
# 和 sbwml 一样: 写 CONFIG_KERNEL_LRNG=y, 由 generic-25.12/0006 补丁给 OpenWrt 加的
# Kernel/Configure hook 把 CONFIG_LRNG* 整组写进内核 .config.set。
# (重复赋值会让 kconfig "Restart config", 但 01 已经在 Kernel/Compile* 开头挂了
#  olddefconfig, 把 .config 补全, 所以不会再交互提问)
if [ "$ENABLE_LRNG" = "y" ]; then
    echo -e "\n# Kernel - LRNG" >> .config
    echo "CONFIG_KERNEL_LRNG=y" >> .config
    echo "# CONFIG_PACKAGE_urandom-seed is not set" >> .config
    echo "# CONFIG_PACKAGE_urngd is not set" >> .config
fi

# kernel - enable BBRv3
# 补丁由 01-prepare_base-mainline.sh 无条件打(原地升级 tcp_bbr.c), 这里只保证 kmod 被选中:
# 该 kmod 会 modprobe tcp_bbr 并把 net.ipv4.tcp_congestion_control 设成 bbr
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

# ---------------------------------------------------------------------------
# Toolchain Cache
#   BUILD_FAST=y 时下载预制工具链 (build_dir/dl/staging_dir/tmp),
#   资产由 MinimaxFlora/openwrt_caches 的 workflow 生成:
#     toolchain_<libc>_<arch>_gcc-<version>[_ccache].tar.zst
#   下载失败不致命: 自动退回完整编译。
# ---------------------------------------------------------------------------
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

# 确认 kconfig 真的选中了请求的 gcc 版本
if ! grep -q "^CONFIG_GCC_USE_VERSION_${gcc_version}=y" .config; then
    echo -e "\n${RED_COLOR}gcc ${gcc_version} is not available in this source tree.${RES}"
    if [ "$gcc_version" = "16" ]; then
        echo -e "${YELLOW_COLOR}gcc 16 needs zerowrt/patch/generic-25.12/0013-toolchain-gcc-add-support-for-GCC-16.patch (applied by 00-prepare_base.sh)${RES}"
    fi
    exit 1
fi

# OTA metadata: 写入 /etc/ota/build.json, 并给 ota.json 生成脚本留一份副本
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
    # ZEROWRT_ONLY_PACKAGE=package/feeds/packages/xxx 时只编这一个包(用于 CI 里单独验证某个包)
    if [ -n "${ZEROWRT_ONLY_PACKAGE:-}" ]; then
        echo -e "\r\n${GREEN_COLOR}Building only: $ZEROWRT_ONLY_PACKAGE${RES}\r\n"
        # 先保证 host 工具和工具链就绪; 单包目标本身不会去编 tools/toolchain
        make -j$cores tools/install || make -j$cores tools/install V=s || exit 1
        make -j$cores toolchain/install || make -j$cores toolchain/install V=s || exit 1
        # kmod 依赖内核已配置并编好(.config / Module.symvers), 否则报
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
    # 只刷新自己写入的构建时间, 保留上游 os-release 里的 OPENWRT_BUILD_DATE(%B)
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

# ---------------------------------------------------------------------------
# 把编译失败的包日志打出来。
# build.sh 用 IGNORE_ERRORS="n m" 编, 个别包失败不会中断构建, 只会打印一行
# "ERROR: package/xxx failed to build."; OpenWrt 把每个包的完整输出写在 logs/package 下,
# 这里把有 error 的日志尾部打出来, 方便在 CI 日志里直接看到原因。
# ---------------------------------------------------------------------------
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

# OTA 元数据副本放到固件目录, 供 gen_ota_index.py 使用
if [ -f ota-meta.json ] && [ -d "bin/targets/$target_dir" ]; then
    cp -f ota-meta.json "bin/targets/$target_dir/ota-meta.json"
fi

# ---------------------------------------------------------------------------
# kmods 打包（对齐 sbwml/r4s_build_script）
#   目录名 = <内核版本>~<vermagic>-r1，和 .vermagic 里算出来的 md5 一致，
#   所以固件里 `grep kernel /etc/apk/world` 得到的版本号刚好能拼出源地址。
#   索引由 kmod-sign 用同一把 private-key.pem 重签，固件自带它的公钥。
# ---------------------------------------------------------------------------
if [ "${NO_KMOD:-}" != "y" ] && [ -d "bin/targets/x86/64/packages" ] && [ -f private-key.pem ]; then
    kmod_hash=$(grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}')
    kmodpkg_name="${kernel_version}~${kmod_hash}-r1"
    echo -e "${GREEN_COLOR}kmods:${RES} $kmodpkg_name"

    rm -rf "$kmodpkg_name"
    cp -a bin/targets/x86/64/packages "$kmodpkg_name"
    rm -f "$kmodpkg_name"/Packages*
    for f in bin/packages/x86_64/base/rtl88*a-firmware*.apk; do
        [ -e "$f" ] && cp -a "$f" "$kmodpkg_name"/ 2>/dev/null || true
    done

    if curl -fsS "$mirror/zerowrt/kmod-sign" -o /tmp/zw-kmod-sign \
            && bash /tmp/zw-kmod-sign "$kmodpkg_name" private-key.pem; then
        tar zcf "x86_64-${kmodpkg_name}.tar.gz" "$kmodpkg_name"
        echo -e "${GREEN_COLOR}kmods archive:${RES} x86_64-${kmodpkg_name}.tar.gz ($(du -h "x86_64-${kmodpkg_name}.tar.gz" | cut -f1))"
    else
        echo -e "${RED_COLOR}kmod-sign failed, skip kmods archive${RES}"
    fi
    rm -rf "$kmodpkg_name"
else
    echo -e "${YELLOW_COLOR}kmods: skipped (NO_KMOD=$NO_KMOD, key=$([ -f private-key.pem ] && echo yes || echo no))${RES}"
fi

exit 0
