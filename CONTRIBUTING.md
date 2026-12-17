# Contributing

Thanks for your interest in improving **ZeroWrt** (ZeroWrt firmware).

## Before you start

- Search existing [issues](https://github.com/MinimaxFlora/ZeroWrt/issues)
  first — your bug or idea may already be tracked.
- For bugs, include the firmware version (release tag), where it fails and the
  error summary. **Never paste secrets** (tokens, private keys) into issues.
- AI tools and new contributors: read [`docs/ai-quickstart.md`](docs/ai-quickstart.md) first.

## Development

The firmware is built by
[gh-action-imagebuilder](https://github.com/MinimaxFlora/gh-action-imagebuilder)
from the official OpenWrt ImageBuilder; this repository only holds the package
list, the build/release workflow and documentation.

- Package changes go in `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` (one per line). A package must
  exist in the official feed or in the two self-hosted feeds
  (`opkg.tatalvpai.vip` / `package.tatalvpai.vip`) for both series
  (24.10 / 25.12) and both architectures (x86_64 / aarch64_generic), or the
  build hard-fails. Fix missing packages in the feed repositories, not here.
- Shell code: `bash -n`, ShellCheck and `shfmt -i 4` must pass; comments
  are in English and explain *why*, not *what* (Clean Code).
- User-visible changes update all five READMEs; all share the single
  `assets/banner.jpg`.
- No empty commits. Batch local changes, test, push once.

## Verification

```bash
bash tests/run.sh
shellcheck scripts/*.sh tests/*.sh
shfmt -i 4 -d scripts tests
```

The QC workflow runs the same checks; the build workflow additionally asserts
every package in `config/24-config-common` / `config/25-config-common` + `config/<24|25>-config-musl-<x86_64|rockchip>` is present in the firmware manifest
before publishing a release.
