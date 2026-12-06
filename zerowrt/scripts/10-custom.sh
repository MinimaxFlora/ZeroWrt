#!/bin/bash
#
# 10-custom.sh
# Local custom hook: build.sh runs it once after 00~05.
# Put your own patch / package / sed edits here, leave it empty if unused.
#
# Available variables: $mirror $platform $target_dir $gcc_version $LAN $ROOT_PASSWORD
#

# Example: add a private package
# git clone --depth=1 https://github.com/<you>/<repo> package/new/<name>

# Example: apply a private patch
# curl -fsS "$mirror/zerowrt/patch/custom/0001-foo.patch" | patch -p1
