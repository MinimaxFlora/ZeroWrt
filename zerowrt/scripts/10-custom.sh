#!/bin/bash
#
# 10-custom.sh
# 个人自定义钩子: build.sh 会在 00~05 之后执行一次。
# 放自己的 patch / 包 / sed 修改, 不需要时留空即可。
#
# 可用变量: $mirror $platform $target_dir $gcc_version $LAN $ROOT_PASSWORD
#

# 示例: 追加一个私有包
# git clone --depth=1 https://github.com/<you>/<repo> package/new/<name>

# 示例: 打一个私有补丁
# curl -fsS "$mirror/zerowrt/patch/custom/0001-foo.patch" | patch -p1
