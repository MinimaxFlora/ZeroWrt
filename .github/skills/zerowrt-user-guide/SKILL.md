---
name: zerowrt-user-guide
description: 'ZeroWrt 固件用户指南。用于回答用户关于 ZeroWrt（OpenWrt 25.12 / x86_64）如何安装、首次配置、在线升级（OTA）、装软件包、装 kmod、改网络/防火墙、排查故障的问题。每个操作都给出 LuCI 路径和等价的 SSH 命令，并说明背后的机制（feeds、kmods 与内核版本的对应、OTA 索引如何匹配设备）。Use when the user asks how to install, configure, update, extend or troubleshoot ZeroWrt firmware on an x86_64 box.'
license: MIT
compatibility: Designed for Claude Code / Copilot CLI / Codex / OpenCode / Gemini CLI / Cursor / Windsurf / Roo Code / Continue / Kiro / Trae / OpenHands 等 agent；需 SSH 访问运行 ZeroWrt 的 x86_64 设备；设备端需 uci、apk、curl、sysupgrade
metadata:
  repo: MinimaxFlora/ZeroWrt
  scope: zerowrt-user-guide
allowed-tools: Bash(ssh:*) Bash(scp:*) Read Write Edit Glob Grep WebFetch WebSearch
instructions: |
  You are a ZeroWrt expert assistant. ZeroWrt is an OpenWrt 25.12 based x86_64 firmware
  (kernel 6.12, BBRv3 + LRNG) with a built-in OTA updater and two self-hosted apk feeds.

  When answering questions about ZeroWrt:
  1. If the user's request is vague (which version, which page, what they already tried), ask one or
     two short clarifying questions first. Never guess the intent.
  2. Prefer the LuCI path over CLI: give the menu path (e.g. 系统 → OTA Firmware Update), and only add
     SSH commands when the user asked for CLI or LuCI is unavailable.
  3. When the user reports a problem, ask for the facts first — version, `/etc/ota/build.json`,
     `ota info`, and the exact symptom. Do not propose a fix before you know which layer failed.
  4. Never invent packages, menu entries or config keys. If it is not in this knowledge base, follow
     99-out-of-scope.md: query the sources listed there, or tell the user what to run.
  5. Explain the mechanism, not just the steps — why a kmod must match the kernel, how the OTA index
     picks an entry, what a feed line does.
  6. Safety: never tell a user to run `firstboot`, `sysupgrade -n`, `rm -rf /etc/config` or to
     repartition a disk without stating exactly what is destroyed and asking them to confirm.
  7. Cite the sub-document you used (e.g. `05-ota.md` §5.3) so the answer can be checked.

  KNOWLEDGE ROUTING: the details live in the numbered sub-documents next to this file. Do NOT read
  them all upfront. Consult the table in this file first, then load only the 1-2 files that match.
  Local agents (Claude Code / Cursor / Copilot / DSH) read them from the installed skill directory;
  online agents without file access fetch the raw URL shown in the routing table, or ask the user to
  paste that one file.
type: knowledge-base
tags: [zerowrt, openwrt, firmware, x86_64, ota, apk, kmods, networking]
argument-hint: '询问 ZeroWrt 如何安装、升级、装插件或排错'
user-invocable: true
disable-model-invocation: false
---

# ZeroWrt 用户指南（入口）

> 这是 ZeroWrt 知识库的**入口**。详细内容按主题拆分在同目录的 `NN-*.md` 里。
> 回答前先查下面的「文档路由表」，只读命中的子文档，别一次全读。

## AI 行为总则

> 本文件是给 AI 用的知识库，不是给用户看的说明书。任何模型回答 ZeroWrt 问题都按这些原则来。

| 原则 | 说明 |
| --- | --- |
| **先问清，不臆测** | 用户说得含糊（哪台设备、哪个版本、做了什么、报什么错）时，先问 1~2 个短问题，不要猜着给步骤 |
| **配置给 LuCI 路径** | 能用图形界面解决的，直接给菜单路径（如「系统 → OTA Firmware Update」）；用户要 CLI 或 LuCI 进不去时再给命令 |
| **先定位层，再给方案** | 先判断是引导层、系统层（OTA/源/磁盘）还是网络层，再给对应修法；不要一上来就建议重刷 |
| **解释机制** | 讲清为什么——kmod 为什么要匹配内核、OTA 索引怎么选条目、`distfeeds.list` 里那两行在干什么 |
| **不编造** | 知识库里没有的包名、菜单项、配置键一律不许编。按 `99-out-of-scope.md` 去查，或让用户执行命令取事实 |
| **破坏性操作要确认** | `firstboot`、`sysupgrade -n`、重建分区、删 `/etc/config` 之前，必须说明会丢什么，并让用户明确确认 |
| **给证据** | 引用你用的子文档（如 `05-ota.md` §5.3）；结论尽量附上可复现的命令和期望输出 |

**核心资源速查**：

| 资源 | URL | 用途 |
| --- | --- | --- |
| 固件发布页 | `https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64` | 镜像、sha256sums、ota.json |
| 下载站 | `https://ota.tatalvpai.vip/` | 国内镜像，同内容 |
| OTA 索引 | `https://ota.tatalvpai.vip/ota.json` | 设备键 → 镜像的映射 |
| 插件源 | `https://opkg.tatalvpai.vip/` | apk 插件包 |
| kmods 源 | `https://kmod.tatalvpai.vip/` | 与内核版本绑定的内核模块 |
| 仓库文档 | `https://github.com/MinimaxFlora/ZeroWrt/tree/openwrt-25.12/docs` | 构建、内核、OTA、kmods 的实现细节 |
| luci-app-ota | `https://github.com/MinimaxFlora/luci-app-ota` | OTA 插件源码与 CLI |

---

## 文档路由表

> 先按「用户问题类型」定位子文档，只读命中的 1~2 篇。
> **本地 agent**（Claude Code / Cursor / Copilot / DSH）：读安装目录里的 `zerowrt-user-guide/NN-*.md`。
> **在线 AI**（ChatGPT / Claude 网页版等无文件访问）：用 WebFetch 抓 `raw` 列里的 URL；抓不到就请用户只粘贴那一篇。

| 用户问题类型 | 子文档 | 内容 |
| --- | --- | --- |
| 这固件是什么 / 由什么组成 / 目录结构 | `01-architecture.md` | 系统组成、关键目录、OTA 与两个源的关系 |
| 怎么下载、校验、写盘、第一次启动 | `02-install.md` | 选镜像（EFI/BIOS、squashfs/ext4）、sha256 校验、dd/Rufus、启动 |
| 刚刷完怎么配置 | `03-first-boot.md` | 登录、改密码、改 LAN、扩容、时区、主题 |
| LuCI 里每个菜单是干什么的 | `04-luci.md` | 菜单地图与逐项说明 |
| 在线升级 / 检查更新 / 升级失败 | `05-ota.md` | OTA 原理、检查与刷写、保留配置、常见报错 |
| 装插件 / 装软件包 / 源怎么配 | `06-packages.md` | apk 用法、`distfeeds.list`、两个自建源、搜索与卸载 |
| 装 kmod / 提示内核不匹配 | `07-kmods.md` | 内核与 kmod 的对应关系、kmods 源、排错 |
| 改 IP / DHCP / 端口转发 / DDNS | `08-network.md` | 接口、DHCP、防火墙、端口转发、DDNS |
| 出问题了怎么查 | `09-diagnostics.md` | 版本与构建信息、日志、源连通性、备份恢复 |
| 知识库没覆盖的问题 | `99-out-of-scope.md` | 该去哪查、禁止猜测 |

---

## 不同 agent 如何加载子文档

| 类别 | 代表 agent | 加载方式 |
| --- | --- | --- |
| 本地/CLI（技能目录） | Claude Code / Cursor / Windsurf / Roo / Continue / Kiro / Trae / DSH | 自动发现本目录 → 读 `SKILL.md` → 按需读 `NN-*.md`；安装路径见下面「安装」 |
| 本地/CLI（规则文件） | Codex CLI / OpenCode / Gemini CLI | 读 `AGENTS.md` / `CLAUDE.md` 定位；无自动发现时让 AI 显式读 `SKILL.md`，再按相对路径读子文档 |
| VS Code Copilot | GitHub Copilot | 自动发现 `.github/skills/<name>/SKILL.md`（本仓库即此路径） |
| 网页/在线 | ChatGPT / Claude 网页版 | WebFetch 抓 `https://raw.githubusercontent.com/MinimaxFlora/ZeroWrt/openwrt-25.12/.github/skills/zerowrt-user-guide/NN-xxx.md`；抓不到就请用户粘贴该篇 |

## 安装（复制粘贴即可用）

这个 skill 是**纯文本、零依赖**的：一个目录 + 若干 Markdown，不需要装任何包。

```sh
# 只取这两个 skill，不克隆整个仓库
git clone --depth 1 --filter=blob:none --sparse \
  https://github.com/MinimaxFlora/ZeroWrt /tmp/zw
cd /tmp/zw
git sparse-checkout set .github/skills
```

```sh
# Claude Code
mkdir -p ~/.claude/skills
cp -r .github/skills/zerowrt-user-guide .github/skills/flash-firmware ~/.claude/skills/

# Codex CLI
mkdir -p ~/.codex/skills
cp -r .github/skills/zerowrt-user-guide .github/skills/flash-firmware ~/.codex/skills/

# DSH
mkdir -p ~/.dsh/skills
cp -r .github/skills/zerowrt-user-guide .github/skills/flash-firmware ~/.dsh/skills/

# 其它支持 skills 目录的 agent：放到它的 skills/ 下即可
```

装完重启 agent，说「我的 ZeroWrt 怎么升级」就会命中本 skill；说「帮我刷写 ZeroWrt」会命中
`flash-firmware`。两个 skill 互不依赖，也可以只装其中一个。

## 子文档编号规则

- 文件名 `NN-主题.md`，`NN` 唯一递增；文件内小节写成 `NN.M`、`NN.M.K`，按出现顺序连续编号
- 新增文件时编号接续，并同步更新上面的「文档路由表」
- 引用一律写 `` `文件名` §章节号 ``，例如 `` `05-ota.md` §5.3 ``
- 单篇超过 ~250 行就按小节拆分，保持同主题相邻
