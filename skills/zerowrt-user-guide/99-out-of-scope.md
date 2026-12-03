## Out of scope

> **Purpose**: where to look when this knowledge base does not cover the question. **Never guess and
> never invent.**

This knowledge base covers the **user side**: installation, first boot, LuCI, OTA, packages, kmods,
networking and diagnostics. Everything below is outside it — look it up in the listed source, or tell
the user where to find it. Do not answer from memory.

| Topic | Where to look | Notes |
| --- | --- | --- |
| Firmware build, compiler flags, patches | `https://github.com/MinimaxFlora/ZeroWrt/tree/openwrt-25.12/docs` | `docs/build.md`, `docs/kernel.md`, `docs/architecture.md` |
| How the OTA index and device keys are built | `docs/ota.md` | index schema, matching rules, generation chain |
| How the kmods feed is produced | `docs/kmods.md` | vermagic, signing, `kmod-snapshot`, sync |
| Behaviour of the luci-app-ota code | `https://github.com/MinimaxFlora/luci-app-ota` | CLI and rpcd source |
| Upstream OpenWrt features (LuCI menus, dnsmasq, firewall syntax) | `https://openwrt.org/docs/start` | official documentation |
| How a third-party plugin works | that plugin's own repository | e.g. PassWall, nikki, mosdns, Lucky |
| Kernel parameters, sysctl, driver details | kernel documentation / upstream repo | never hand out sysctl values from memory |
| A firmware bug (crash, failed OTA, missing package) | `https://github.com/MinimaxFlora/ZeroWrt/issues` | search first, then open an issue with the output of `09-diagnostics.md` section 9.1 |

## How to proceed

1. Decide whether the question is outside this knowledge base
2. Find the matching source in the table and **look it up** (WebFetch or search) instead of asking the
   user to do it
3. Translate and adapt the answer to this firmware's context; do not just drop a link
4. Name the source at the end ("from `docs/kmods.md`", "from the OpenWrt documentation")
5. If it cannot be found, say so and point at the next place to ask

## Never do this

- Never invent a LuCI menu, package name or UCI key that does not exist
- Never suggest a destructive command that is not documented here (`firstboot`, `mkfs`,
  `rm -rf /etc/config`)
- Never present a guess as a fact; say it is uncertain and give a command that settles it
- Never decide on the user's behalf to wipe settings or re-flash — state the consequences and let them
  choose
