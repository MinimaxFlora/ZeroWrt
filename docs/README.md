# docs

ZeroWrt documentation. **If you are an AI tool, read [`ai-quickstart.md`](ai-quickstart.md) first**:
it gives the repository overview, the build chain and all hard constraints in the shortest form.

| Document | Contents |
| --- | --- |
| [`ai-quickstart.md`](ai-quickstart.md) | 5-minute entry point for AI tools / newcomers: structure, flow, constraints, common pitfalls |
| [`architecture.md`](architecture.md) | Step-by-step breakdown of the build flow, what each script does, how config files are merged |
| [`build.md`](build.md) | All environment variables / parameters, device table, local and CI builds |
| [`kernel.md`](kernel.md) | Kernel patches (BBRv3 / LRNG / BTF), apply order, olddefconfig hook, clang kernel |
| [`toolchain-cache.md`](toolchain-cache.md) | `openwrt_caches` repository, cache generation and use, naming rules, ordering requirements |
| [`ota.md`](ota.md) | `ota.json` structure, `gen_ota_index.py`, device key matching rules, full OTA chain |
| [`kmods.md`](kmods.md) | Self-hosted kmods feed: vermagic, `kmod-sign`, `kmod-snapshot`, sync site, firmware integration |
| [`../skills/flash-firmware/`](../skills/flash-firmware/SKILL.md) | **Flashing skill for AI agents**: pick an image, verify, write to disk with Etcher/Rufus or dd, import into PVE/ESXi, OTA, post-flash self-check |
| [`../skills/zerowrt-user-guide/`](../skills/zerowrt-user-guide/SKILL.md) | **User guide for AI agents**: install, first config, OTA, package feeds, kmods, network, troubleshooting |
| [`firewall4.md`](firewall4.md) | Firewall4 enhancement patches (fullcone / bcm-fullcone / custom nft) |
| [`troubleshooting.md`](troubleshooting.md) | Known failure modes and conclusions (kconfig interactive prompts, gcc16, clang, `IGNORE_ERRORS`...) |
| [`release.md`](release.md) | Release artifact list, image naming, release flow, OTA index publishing |

## Maintenance conventions

- When you change behavior, change the matching doc in the same commit
- Commands in the docs must be copy-paste runnable
- Conclusions should carry **evidence** (log excerpts, verification commands) so later readers can
  judge whether they still hold
