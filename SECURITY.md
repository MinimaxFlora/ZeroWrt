# Security Policy

## Supported versions

Only the **`openwrt-25.12` branch and the latest `X86_64` release** are maintained. Older firmware is
not updated any more.

| Version | Maintained |
| --- | --- |
| Latest commit on `openwrt-25.12` | ✅ |
| Latest build of the `X86_64` release | ✅ |
| Older releases / other branches | ❌ |

## Reporting a vulnerability

**Do not report security issues in a public issue.** Use GitHub's private channels:

1. Open <https://github.com/MinimaxFlora/ZeroWrt/security/advisories/new>
2. Or mail the maintainer directly (address on the GitHub profile)

Please include: affected version, trigger conditions, reproduction steps and possible impact.
I will credit you in `SECURITY.md` or in the release notes (if you want).

## Known risks (important)

### 1. The apk signing private key is in a public repository

`zerowrt/patch/key.tar.gz` contains:

```
private-key.pem   ~227 B, mode 600
public-key.pem     178 B
kmod-sign          668 B
```

`build.sh` extracts it after `cd openwrt`, which makes the build enable `CONFIG_SIGNED_PACKAGES=y` and
sign `packages.adb` (the apk index) with this key; `package/base-files/Makefile` then installs
`public-key.pem` into the firmware at `/etc/apk/keys/`.

**Impact**: because the private key is public, anyone can sign a package that this firmware trusts.
The `apk add` chain of trust therefore gives you no protection against an attacker who can modify your
feeds or sit in the middle.

**Recommendations**:

- Personal / LAN use: acceptable, just do not expose the box to untrusted networks
- Distributing to others: move the key into GitHub Secrets and inject it at build time (`build.sh`
  already supports the "no `private-key.pem` → no `CONFIG_SIGNED_PACKAGES`" path), or turn
  `CONFIG_SIGNED_PACKAGES` off and let users accept unsigned packages
- **Do not** reuse this key to sign anything else

### 2. Default credentials

The release notes mention the default LAN address and root password (`password`).
Change it right after flashing: `passwd`, and LuCI → System → Administration.

### 3. The build scripts pull a lot of third-party code

`zerowrt/scripts/02-prepare_package.sh` clones dozens of third-party repositories (luci apps, drivers,
helloworld, ...) and `build.sh` downloads the toolchain cache from `openwrt_caches`. None of that code
is controlled by this repository. For a fully reproducible / auditable build:

- fork every repository listed in `02` and pin it to a commit
- build the toolchain yourself (`BUILD_TOOLCHAIN=y`) instead of downloading it

### 4. The toolchain cache is not signature-checked

`BUILD_FAST=y` merely downloads the `tar.zst` and unpacks it — there is no hash check. It comes from
your own `openwrt_caches` release, but if that account is compromised the cache can be replaced with
arbitrary content (i.e. arbitrary code execution). If that matters to you, use `BUILD_FAST=n` and
build the toolchain from source.

## When reporting problems with build artifacts, include

- the run link (or the full local command)
- `zerowrt-x86-64-generic.manifest` (the package list)
- `sha256sums.txt`
- the `V=s` log of the failing package (the build script prints it automatically)
