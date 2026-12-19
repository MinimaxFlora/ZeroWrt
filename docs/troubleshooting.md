# Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Daily run succeeds but no release | `v<latest>` already exists | Expected. Dispatch manually if a rebuild is intended (it deletes and recreates the release + tag automatically) |
| `unable to select packages: luci-app-…` | Package absent for the built series/arch in official + all feeds | Check feed `index.json` ([feeds.md](feeds.md)); fix in the feed repo or drop the package |
| Manifest assertion: missing package | Package dropped during build (feed stale, renamed, nonshared artifact not collected) | Inspect the feed index and the build log; never weaken `scripts/assert-manifest.sh` |
| Manifest assertion: dnsmasq coexists | `-dnsmasq` swap broke in the builder | Fix in gh-action-imagebuilder; dnsmasq-full must replace dnsmasq |
| Version detection fails | downloads.openwrt.org unreachable or layout changed | `scripts/detect-version.sh` tries `.versions.json` then the directory listing; check both URLs |
| Release exists but assets are old | Package/default change pushed after the release | Dispatch manually; the old release + tag are deleted and recreated (checksums change under the same tag) |
| Router unreachable after flash | LAN is `10.0.0.1`, not `192.168.1.1` | Browse to `http://10.0.0.1`, root / `password`, then change the password |
| Package-manager (`opkg`/`apk`) signature errors on router | Feed key rotated without firmware rebuild | Rebuild/republish feeds and firmware together ([feeds.md](feeds.md)) |
| QC fails on shfmt | Shell formatting drift | `shfmt -i 4 -w scripts tests`, re-run `bash tests/run.sh` |
