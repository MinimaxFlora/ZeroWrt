#!/bin/sh
# 兼容入口: 真正的脚本在 zerowrt/build.sh (和 r4s_build_script 的 openwrt/build.sh 位置一致)
#
# 在 Linux / macOS 上可以把它换回真正的符号链接:
#   rm build.sh && ln -s zerowrt/build.sh build.sh
# 或者在已提交的仓库里改成 git 符号链接:
#   git rm --cached build.sh
#   printf 'zerowrt/build.sh' | git hash-object -w --stdin   # 记下输出的 blob hash
#   git update-index --add --cacheinfo 120000,<blob-hash>,build.sh
#
# 注意: 和上游一样, 这个脚本是在"构建目录"里执行的, 会在当前目录创建 openwrt/:
#   mkdir -p ~/build && cd ~/build && bash /path/to/ZeroWrt/build.sh release x86_64
exec "$(dirname "$0")/zerowrt/build.sh" "$@"
