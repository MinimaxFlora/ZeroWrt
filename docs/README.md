# Documentation

English documentation for **ZeroWrt** (ZeroWrt firmware), written so an
AI tool or a new contributor can become productive without prior context.
Structured like [ZeroWrt's docs](https://github.com/MinimaxFlora/ZeroWrt/tree/openwrt-25.12/docs)
and [gh-action-imagebuilder's docs](https://github.com/MinimaxFlora/gh-action-imagebuilder/tree/master/docs).

| Document | Read it when |
| --- | --- |
| [ai-quickstart.md](ai-quickstart.md) | First. Five-minute overview, build chain, hard constraints |
| [architecture.md](architecture.md) | You need to know how detection, build and release fit together |
| [build.md](build.md) | You change the workflow, package list or defaults, or verify locally |
| [feeds.md](feeds.md) | A package is missing or you touch feed / signing-key assumptions |
| [release.md](release.md) | You publish, re-release or debug a missing release |
| [troubleshooting.md](troubleshooting.md) | Something failed and you need the known cause fast |

## Maintenance rules

- AI tools read `ai-quickstart.md` before changing anything.
- A behavior change updates the affected document in the same commit.
- Commands in these docs are copy-pasteable from the repository root.
- Claims carry evidence: workflow run, manifest line, or file path.
