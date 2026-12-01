# 安全策略

## 支持范围

本项目只维护 **`openwrt-25.12` 分支 + 最新的 `X86_64` release**。更早的固件不再更新。

| 版本 | 是否维护 |
| --- | --- |
| `openwrt-25.12` 分支最新提交 | ✅ |
| `X86_64` release 最新一次构建 | ✅ |
| 更早的 release / 其它分支 | ❌ |

## 报告漏洞

**不要用公开 issue 报安全问题。** 请用 GitHub 的私有渠道：

1. 打开 <https://github.com/MinimaxFlora/ZeroWrt/security/advisories/new>
2. 或者直接给仓库维护者发邮件（见 GitHub 主页）

请说明：影响的版本 / 触发条件 / 复现步骤 / 可能的后果。收到后我会在 `SECURITY.md`
或 release notes 里公开致谢（如果你愿意）。

## 已知风险（重要）

### 1. apk 签名私钥在公开仓库里

`zerowrt/patch/key2.tar.gz` 里包含：

```
private-key.pem   668B?  -> 实际 227B, 权限 600
public-key.pem     178B
kmod-sign          668B
```

`build.sh` 在 `cd openwrt` 之后会把它解出来，于是构建会打开
`CONFIG_SIGNED_PACKAGES=y`，用这把私钥给 `packages.adb`（apk 索引）签名，
`package/base-files/Makefile` 再把 `public-key.pem` 装进固件的 `/etc/apk/keys/`。

**后果**：由于私钥是公开的，任何人都能签出一个被本固件信任的软件包。也就是说
`apk add` 的信任链对"能改你的源或中间人"的攻击者没有防护作用。

**建议**：

- 只是自己用 / 内网用：可以接受，别把固件暴露在不可信网络里
- 要分发给别人：把私钥挪进 GitHub Secrets，构建时注入（`build.sh` 已经支持
  "没有 `private-key.pem` 就不开 `CONFIG_SIGNED_PACKAGES`" 的路径），
  或者干脆关掉 `CONFIG_SIGNED_PACKAGES` 并让用户自己接受未签名包
- **不要**把这把私钥用来签任何其它项目

### 2. 默认口令

release notes 里会写默认 LAN 地址和 root 密码（默认 `password`）。
刷完请第一时间改掉：`passwd`，以及 LuCI → 系统 → 管理权。

### 3. 构建脚本从网络拉取大量第三方内容

`zerowrt/scripts/02-prepare_package.sh` 会 `git clone` 几十个第三方仓库
（luci-app、驱动、helloworld 等），`build.sh` 还会从 `openwrt_caches` 下载工具链缓存。
这些都不是本仓库控制的代码。想完全可复现 / 可审计，请：

- 把 `02` 里的仓库全部 fork 并锁定 commit
- 自己构建工具链缓存（`BUILD_TOOLCHAIN=y`）而不是下载

### 4. 工具链缓存没有签名校验

`BUILD_FAST=y` 只是下载 `tar.zst` 解开，没有校验哈希。它来自你自己的
`openwrt_caches` release，但如果账号被入侵，缓存可以被替换成任意内容（等于任意代码执行）。
介意的话用 `BUILD_FAST=n` 从源码编工具链。

## 报告构建产物问题时请附带

- run 链接（或本地完整命令）
- `zerowrt-x86-64-generic.manifest`（包清单）
- `sha256sums.txt`
- 失败包的 `V=s` 日志（构建脚本会自动打印）
