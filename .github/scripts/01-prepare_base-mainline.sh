#!/bin/bash -e

# 添加 AutoCore 系统信息与硬件监控组件
git clone --depth=1 -b openwrt-25.12 https://github.com/MinimaxFlora/autocore package/system/autocore

# kenrel Vermagic
sed -ie 's/^\(.\).*vermagic$/\1cp $(TOPDIR)\/.vermagic $(LINUX_DIR)\/.vermagic/' include/kernel-defaults.mk
grep HASH target/linux/generic/kernel-6.12 | awk -F'HASH-' '{print $2}' | awk '{print $1}' | md5sum | awk '{print $1}' > .vermagic
