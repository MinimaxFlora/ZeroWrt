---
name: zerowrt-user-guide
description: 'ZeroWrt firmware user guide. Answers how to install, configure, update (OTA), extend and troubleshoot ZeroWrt — an OpenWrt 25.12 based x86_64 firmware. Every task gives the LuCI path and the equivalent SSH command, plus the mechanism behind it (feeds, kmods-to-kernel matching, how the OTA index picks an entry). Use when the user asks how to install, configure, update, extend or troubleshoot ZeroWrt firmware on an x86_64 box.'
license: MIT
compatibility: Designed for Claude Code / Copilot CLI / Codex / OpenCode / Gemini CLI / Cursor / Windsurf / Roo Code / Continue / Kiro / Trae / OpenHands and similar agents; needs SSH access to the x86_64 device running ZeroWrt; the device needs uci, apk, curl and sysupgrade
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
  2. Prefer the LuCI path over CLI: give the menu path (e.g. System -> OTA Firmware Update), and only
     add SSH commands when the user asked for CLI or LuCI is unavailable.
  3. When the user reports a problem, ask for the facts first — version, /etc/ota/build.json,
     `ota info`, and the exact symptom. Do not propose a fix before you know which layer failed.
  4. Never invent packages, menu entries or config keys. If it is not in this knowledge base, follow
     99-out-of-scope.md: query the sources listed there, or tell the user what to run.
  5. Explain the mechanism, not just the steps — why a kmod must match the kernel, how the OTA index
     picks an entry, what a feed line does.
  6. Safety: never tell a user to run `firstboot`, `sysupgrade -n`, `rm -rf /etc/config` or to
     repartition a disk without stating exactly what is destroyed and asking them to confirm.
  7. Cite the sub-document you used (e.g. `05-ota.md` section 5.3) so the answer can be checked.

  KNOWLEDGE ROUTING: the details live in the numbered sub-documents next to this file. Do NOT read
  them all upfront. Consult the table in this file first, then load only the 1-2 files that match.
  Local agents (Claude Code / Cursor / Copilot / DSH) read them from the installed skill directory;
  online agents without file access fetch the raw URL shown in the routing table, or ask the user to
  paste that one file.
type: knowledge-base
tags: [zerowrt, openwrt, firmware, x86_64, ota, apk, kmods, networking]
argument-hint: 'Ask how to install, update, extend or troubleshoot ZeroWrt'
user-invocable: true
disable-model-invocation: false
---

# ZeroWrt User Guide (entry point)

> This is the **entry point** of the ZeroWrt knowledge base. The detail lives in the numbered
> `NN-*.md` files next to this one. Check the routing table below first and read only the matching
> sub-document(s) — do not load everything at once.

## How the assistant should behave

> This file is a knowledge base for the model, not a manual for the reader. Any model answering a
> ZeroWrt question should follow these rules.

| Rule | What it means |
| --- | --- |
| **Clarify before answering** | If the request is vague (which box, which version, what was tried, what exactly failed), ask one or two short questions. Never guess the steps. |
| **Prefer the LuCI path** | Solve it in the web UI when possible and give the menu path (e.g. System -> OTA Firmware Update). Give CLI commands only when the user asks, or LuCI is unreachable. |
| **Locate the layer first** | Decide whether it is boot, system (OTA / feeds / disk) or network, then give the fix for that layer. Do not jump to "re-flash it". |
| **Explain the mechanism** | Say why: why a kmod must match the kernel, how the OTA index selects an entry, what the two feed lines do. |
| **Never fabricate** | No invented package names, menu entries or config keys. If it is not here, follow `99-out-of-scope.md` or ask the user to run a command and report back. |
| **Confirm destructive steps** | Before `firstboot`, `sysupgrade -n`, repartitioning or deleting `/etc/config`, state exactly what is lost and get explicit confirmation. |
| **Show evidence** | Cite the sub-document you used (e.g. `05-ota.md` section 5.3) and prefer commands with expected output over prose. |

**Key resources**:

| Resource | URL | Purpose |
| --- | --- | --- |
| Releases | `https://github.com/MinimaxFlora/ZeroWrt/releases/tag/X86_64` | images, sha256sums, ota.json |
| Download site | `https://ota.tatalvpai.vip/` | same files, faster in some regions |
| OTA index | `https://ota.tatalvpai.vip/ota.json` | device key to image mapping |
| Plugin feed | `https://opkg.tatalvpai.vip/` | apk plugin packages |
| kmods feed | `https://kmod.tatalvpai.vip/` | kernel modules bound to the exact kernel |
| Repository docs | `https://github.com/MinimaxFlora/ZeroWrt/tree/openwrt-25.12/docs` | build, kernel, OTA and kmods internals |
| luci-app-ota | `https://github.com/MinimaxFlora/luci-app-ota` | OTA plugin source and CLI |

---

## Routing table

> Pick the sub-document by question type and read only that one (or two).
> **Local agents** (Claude Code / Cursor / Copilot / DSH): read `zerowrt-user-guide/NN-*.md` from the
> installed skill directory or from `skills/zerowrt-user-guide/` in the repository.
> **Online agents** without file access: fetch the raw URL
> `https://raw.githubusercontent.com/MinimaxFlora/ZeroWrt/openwrt-25.12/skills/zerowrt-user-guide/NN-xxx.md`;
> if that fails, ask the user to paste just that one file.

| Question type | Sub-document | Content |
| --- | --- | --- |
| What is this firmware / what is it made of / where do things live | `01-architecture.md` | components, key paths, how OTA and the two feeds relate |
| Download, verify, write to disk, first boot | `02-install.md` | image choice (EFI/BIOS, squashfs/ext4), sha256, dd/Rufus, boot |
| What to do right after flashing | `03-first-boot.md` | login, password, LAN address, disk expansion, timezone, theme |
| What each LuCI menu does | `04-luci.md` | menu map and page-by-page description |
| Online update / check for updates / update failures | `05-ota.md` | how OTA works, check and flash, keeping settings, error table |
| Installing plugins or packages / configuring feeds | `06-packages.md` | apk usage, `distfeeds.list`, the two self-hosted feeds, search and removal |
| Installing kmods / kernel mismatch | `07-kmods.md` | kernel-to-kmod binding, the kmods feed, troubleshooting |
| IP, DHCP, port forwarding, DDNS | `08-network.md` | interfaces, DHCP, firewall, port forward, DDNS |
| Something is broken, how do I diagnose it | `09-diagnostics.md` | version and build info, logs, feed reachability, backup and restore |
| Not covered by this knowledge base | `99-out-of-scope.md` | where to look, never guess |

---

## How each agent loads the sub-documents

| Kind | Agents | How they load |
| --- | --- | --- |
| Local CLI with a skills directory | Claude Code / Cursor / Windsurf / Roo / Continue / Kiro / Trae / DSH | auto-discovers this directory, reads `SKILL.md`, then the matching `NN-*.md`; install path below |
| Local CLI driven by a rules file | Codex CLI / OpenCode / Gemini CLI | reads `AGENTS.md` / `CLAUDE.md`; if there is no auto-discovery, tell the model to read `SKILL.md` explicitly, then the sub-documents by relative path |
| VS Code Copilot | GitHub Copilot | discovers `skills/<name>/SKILL.md` in this repository |
| Web / chat | ChatGPT / Claude web | fetch the raw URL from the routing table; if it cannot fetch, ask the user to paste that file |

## Install (one command, no repository clone)

Use the [`skills`](https://github.com/vercel-labs/skills) CLI:

```sh
# list the skills in this repository, then pick
npx skills add MinimaxFlora/ZeroWrt -g

# install one skill for one agent
npx skills add MinimaxFlora/ZeroWrt --skill zerowrt-user-guide -a claude-code
npx skills add MinimaxFlora/ZeroWrt --skill flash-firmware -a codex

# install both skills for every supported agent
npx skills add MinimaxFlora/ZeroWrt --all
```

`-g` installs into the user directory (available in every project); without it the skills go into the
current project. The CLI supports 80+ agents (`npx skills add --help`).

If the machine has no `git`, the CLI cannot clone the repository — install from the GitHub archive
instead (verified: discovers both skills and copies them correctly):

```sh
npx skills add https://github.com/MinimaxFlora/ZeroWrt/archive/refs/heads/openwrt-25.12.tar.gz -g
```

Prefer a manual copy?

```sh
git clone --depth 1 --filter=blob:none --sparse https://github.com/MinimaxFlora/ZeroWrt /tmp/zw
cd /tmp/zw && git sparse-checkout set skills
mkdir -p ~/.claude/skills && cp -r skills/* ~/.claude/skills/
```

The two skills are independent — installing only one is fine. Restart the agent after installing.

## Numbering rules for sub-documents

- File names are `NN-topic.md`, where `NN` is a unique increasing number; sections inside are written
  as `NN.M` and `NN.M.K`, numbered in order with no gaps
- A new file takes the next number and the routing table above must be updated in the same change
- References are always `` `file.md` section M.N ``, for example `` `05-ota.md` section 5.3 ``
- Split a file once it passes roughly 250 lines, keeping related topics adjacent
