# AI quickstart (5 minutes)

> Goal of this document: an AI or newcomer with no context can read it and then safely change this repository.
> Facts and constraints only, no vision statement.

## 1. What this is

**ZeroWrt** is a set of scripts that build **x86_64** firmware on top of `openwrt/openwrt` **v25.12.x**.
The structure is copied from [sbwml/r4s_build_script](https://github.com/sbwml/r4s_build_script), but the target
platform is **x86/64, kernel 6.12, kernel compiled with clang**.

Two repositories work together:

| Repository | Role |
| --- | --- |
| `MinimaxFlora/ZeroWrt` | Build scripts + patches + `.config` fragments (default branch **`openwrt-25.12`**) |
| `MinimaxFlora/openwrt_caches` | Prebuilt toolchain (tag **`openwrt-25.12`**, branch `main`) |

## 2. Build chain (the only correct order)

```
① change code → push ZeroWrt(openwrt-25.12)
② trigger gcc14/15/16 in openwrt_caches (3 of them, each with two jobs, noccache and ccache)
③ all three success → trigger ZeroWrt's Build release (gcc16)
```

**② must complete before ③**. The firmware build downloads `toolchain_musl_x86_64_gcc-16.tar.zst` and unpacks it into
`build_dir/ dl/ staging_dir/ tmp/`; a cache and scripts that do not come from the same source give unpredictable behavior.

`build.sh` actually does this (order matters):

```
fetch scripts(00/01/02/05/10) → git clone openwrt(v25.12.x) → write feeds.conf(with pins) →
feeds update/install → assemble .config → [BUILD_FAST] download and unpack toolchain cache →
run 00/01/02/05/10 → unpack key.tar.gz(apk keys) → CONFIG_SIGNED_PACKAGES=y →
make defconfig → verify the gcc version really took effect → make -j world → generate ota-meta.json
```

## 3. Directory cheat sheet

```
build.sh                    symlink -> zerowrt/build.sh
zerowrt/build.sh            main script (~700 lines), all environment variables are resolved here
zerowrt/scripts/00..10      build stage scripts, run in numeric order
zerowrt/patch/generic-25.12/  15 OpenWrt tree patches (UPX/LTO/mold/gcc16/clang...)
zerowrt/patch/kernel-6.12/    bbr3(20) / lrng(30) / btf(2), for linux 6.12
zerowrt/patch/clang/          linux-atm / macremapper / netatop
zerowrt/patch/luci/           8 LuCI UI patches (restart dialog/memory/storage/dmesg colors...)
zerowrt/patch/firewall4/      fullcone / bcm-fullcone / flow-offload / custom nft commands
zerowrt/patch/sqm-scripts/    r4s sqm-scripts Makefile (drops the iptables dependency)
zerowrt/patch/key.tar.gz     apk signing private key (public, see SECURITY.md)
zerowrt/patch/packages-patches_gcc16/  elfutils / libwebsockets
zerowrt/25-config-common     .config shared by all devices
zerowrt/25-config-musl-x86   x86_64-only .config
zerowrt/generic/config-*     bpf / lto / mold / dpdk / glibc fragments + upx_list.txt
.github/workflows/build-release.yml   firmware build
.github/workflows/cleanup-workflow-runs.yml  scheduled cleanup of old run records
docs/                        this directory
```

## 4. Hard constraints (break one and the build breaks; each of these cost a broken build)

### 4.1 Kernel config must not assign the same symbol twice

- `CONFIG_KERNEL_<X>` in `.config` is turned into `CONFIG_<X>` in the kernel `.config.target` by OpenWrt with awk
- patch `generic-25.12/0006` adds a `Kernel/Configure` hook to `include/kernel-defaults.mk`
  that appends `CONFIG_LRNG*` / BTF options to `.config.set`
- **the same symbol twice → kconfig `Restart config` → interactive prompt → CI has no stdin → `syncconfig Error 1`**

The fallback is a line that `01-prepare_base-mainline.sh` inserts at the start of
`Kernel/CompileModules/Default` and `Kernel/CompileImage/Default`:

```make
$(KERNEL_MAKE) olddefconfig >/dev/null 2>&1 || true
```

It fills `.config` with defaults, so syncconfig has no "new symbol" to ask about.
**Do not delete this line**; without it the kernel config stage becomes interactive again.

### 4.2 Do not use `CCACHE` as an environment variable name

The workflow once used `CCACHE: 'false'`; `make` inherited it and `sqlite3` (which uses autosetup) treated it as
the ccache command, so the compile command became `false x86_64-...-gcc` and configure decided "compiler unavailable".
It is now `CCACHE_ENABLED`, and `unset CCACHE` runs before `build.sh` is called.

### 4.3 `IGNORE_ERRORS="n m"` swallows package failures

The main build is `make -j$cores IGNORE_ERRORS="n m"`, so an ordinary package failure prints one line,
`ERROR: package/xxx failed to build.`, and then continues. **But a dependency package failure aborts `package/compile`
as a whole** (for example `elfutils` is someone else's dependency; if it breaks, the whole build exits).

At the end the build script does two things automatically:

1. `dump_package_logs`: print the tail of every log under `logs/package/**` that contains error
2. `diag_failed_pkgs_from_log`: grep failed packages from the build log and run `make <pkg>/compile V=s | tail -30` for each

So **any package failure puts the real error in the CI log**; do not guess.

### 4.4 `@BROKEN` can only be added with sed to a single-line `DEPENDS`

`sed 's/^\([[:space:]]*DEPENDS:=.*\)$/\1 @BROKEN/'` on a **multi-line DEPENDS** (line ends with `\`)
breaks the Makefile and reports `recipe commences before first target`.

### 4.5 Patch directories and application order

OpenWrt applies `backport-<ver>` → `pending-<ver>` → `hack-<ver>`.
LRNG contains patches that revert OpenWrt backports (`0026~0029`), so they can only go in `hack-6.12`.

## 5. Common failures → conclusions (details in troubleshooting.md)

| Symptom | Conclusion |
| --- | --- |
| `KMSAN ... (NEW)` / `LTO_CLANG_THIN (NEW)` / `LRNG_AIS2031...(NEW)` + `Restart config` | Kernel config assigns the same symbol twice; the olddefconfig hook covers it; do not write LRNG into `config-6.12` by hand again |
| `sqlite3` : `C compiler...false ...` / `Checking for stdlib.h...not found` | `CCACHE` environment variable leak, see 4.2 |
| `elfutils` fails | missing the gcc16 `900-fix-gcc16-null-dereference-with-lto.patch` (in `05`) |
| `xtables-addons`: `No rule to make target '../mconfig'` | sbwml's fork skips `Makefile.extra`, so `XA_ABSTOPSRCDIR` is empty; use `MinimaxFlora/kmod_packages_net_xtables-addons@openwrt-25.12` (patch 0008 already fixes it: `include $(src)/../mconfig`) |
| `xtables-addons`/`coova-chilli`/`dmx_usb_module` do not compile under clang | switch to sbwml's fork (clang section of `05`) |
| `rtl8812au-ct`/`rtl8852au`/`rtl8822cs` fail | incompatible with clang, marked `@BROKEN` in `05` |
| `No rule to make target 'package/feeds/...'` | feeds not installed (`feeds install -a` failed), not a code problem |
| image name is `openwrt-25.12.6-*` | the workflow Prepare step renames it to `zerowrt-*`; if it was not renamed, that step did not run |
| `Node.js 20 is deprecated` | action versions are old; `.github/dependabot.yml` opens a PR automatically every week |

## 6. Minimal validation when changing code

```bash
bash -n zerowrt/build.sh
bash -n zerowrt/scripts/*.sh
python3 -c "import yaml;yaml.safe_load(open('.github/workflows/build-release.yml'))"
```

Config check only, no compile:

```bash
BUILD=n ENABLE_LTO=y ENABLE_MOLD=y ENABLE_LRNG=y KERNEL_CLANG_LTO=y USE_GCC16=y \
  bash zerowrt/build.sh release x86_64
```

## 7. Security note

`zerowrt/patch/key.tar.gz` contains a **public apk signing private key**. It makes `apk` trust this firmware's packages,
but because the private key is public, anyone can sign with it. Read [`../SECURITY.md`](../SECURITY.md) before distributing firmware.
