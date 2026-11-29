#!/bin/bash -e
#
# 01-prepare_base-mainline.sh
# 主线相关: AutoCore、kernel vermagic
#

# AutoCore: 系统信息与硬件监控组件
rm -rf package/system/autocore
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/autocore package/system/autocore

# kernel vermagic
# 让内核 vermagic 只跟 kernel 版本(hash)相关, 保证同一内核版本下编译的 kmod 可以复用
sed -ie 's/^\(.\).*vermagic$/\1cp $(TOPDIR)\/.vermagic $(LINUX_DIR)\/.vermagic/' include/kernel-defaults.mk
grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}' > .vermagic
