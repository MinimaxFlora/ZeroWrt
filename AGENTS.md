# AGENTS.md

**If you are an AI tool or a new contributor, read [`docs/ai-quickstart.md`](docs/ai-quickstart.md) first.**
It gives the repository overview, the build chain and all hard constraints in the
shortest form. The full documentation set lives in [`docs/`](docs/README.md),
structured like [gh-action-imagebuilder's docs](https://github.com/MinimaxFlora/gh-action-imagebuilder/tree/master/docs).

## Rules that apply to every change

- The firmware name is **ZeroWrt**; release tags mirror the OpenWrt version
  (`v25.12.6` = OpenWrt 25.12.6). Both series are built: latest 24.10.x
  and latest 25.12.x, one release each, each with x86-64 (generic) and
  rockchip-armv8 (friendlyarm_nanopi-r2s/r4s/r5s, plus r76s on 25.12 only)
  assets. Never invent a separate
  version scheme.
- `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` is the single source of truth for the package set.
  Every entry must exist for its series and architecture in the official
  feed or the three signed feeds, and the manifest assertion must stay green.
- Defaults are a public contract: LAN `10.0.0.1`, root password `password`
  (hash-only in the image), nginx + Argon, rootfs 1024 MB.
  Changing them needs a release note.
- Third-party packages come from `openwrt_helloworld` + `openwrt_package` +
  `openwrt_docker`.
  Fix package problems in those repositories, not by vendoring packages here.
- Comments follow Clean Code, in English: explain *why*, not *what*.
- User-visible behavior changes must update all five READMEs. All READMEs
  share `assets/banner.jpg`, the ZeroWrt banner (from
  `MinimaxFlora/ZeroWrt` `docs/assets/banner.jpg`); do not generate
  per-language banner variants.
- Do not create empty commits. Batch local changes, test, push once.
- Verify before pushing: `bash tests/run.sh`, ShellCheck, `shfmt -i 4`, YAML
  parse. See [`docs/build.md`](docs/build.md).
