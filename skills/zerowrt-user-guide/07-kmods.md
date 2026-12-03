## Kernel modules (kmods)

> **Purpose**: answer "how do I install a kmod, why does it report a kernel mismatch, what is the
> kmods feed". This is the easiest trap on a self-built firmware.

### 07.1 Why a kmod must match the kernel

Linux kernel modules are bound to the exact kernel build: the same module compiled for a different
version or different options (a different vermagic) fails to load with `invalid module format`.
OpenWrt therefore stamps every kmod package with the precise version.

ZeroWrt kernel versions look like this:

```
6.12.112~946ca38f89a6f46ad5abc7df4327b90d-r1
└─ kernel ─┘└──────── vermagic (build fingerprint) ────┘└release┘
```

`grep '^kernel=' /etc/apk/world` prints exactly that string. The official `targets` feed can never match
it, which is why the firmware ships its own kmods feed.

### 07.2 How the kmods feed maps to the kernel

The line in `distfeeds.list`:

```
https://kmod.tatalvpai.vip/25.12/targets/x86/64/6.12.112~946ca38f...-r1/packages.adb
                                            └──── identical to the kernel package version ────┘
```

The directory name is the kernel version. Change the kernel and the directory changes; old sources stop
working.

### 07.3 Installing a kmod

```sh
grep '^kernel=' /etc/apk/world              # confirm the local kernel
apk update
apk search kmod-tcp-bbr                     # search
apk add kmod-tcp-bbr                        # install
```

Usually the module must be loaded afterwards:

```sh
modprobe tcp_bbr
lsmod | grep bbr
```

Persistence is handled through `/etc/modules.d/` or the package's own init script.

### 07.4 Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| `apk add kmod-xxx` cannot find the package | the feed's kernel directory does not match this box | `grep '^kernel=' /etc/apk/world` must equal the directory in the URL; a mismatch means firmware and feed disagree |
| `invalid module format` | the module was built for another kernel | same as above; never mix kmods from another firmware |
| feed returns 404 | a newer build replaced the directory and the old one was removed | upgrade the firmware to the matching build |
| `modprobe: module not found` | installed but not loaded | check `/etc/modules.d/`, load it manually |
| `apk update` cannot find the kmods index | the feed is unreachable | `curl -sI <URL>` to test connectivity |

### 07.5 Check that firmware and feed agree

```sh
# local kernel
grep '^kernel=' /etc/apk/world

# directory used by the feed
grep -o 'targets/x86/64/[^/]*' /etc/apk/repositories.d/distfeeds.list

# both must be identical
```

A mismatch usually means old firmware with a new feed, or a hand-edited `distfeeds.list`.

### 07.6 Self-built kernels work too

Every ZeroWrt build publishes its kmod directory as the `kmod-snapshot` release and syncs it to the
site, so both official builds and builds made with the repository instructions can install kmods from
the matching directory. The mechanism is described in the repository document `docs/kmods.md`.
