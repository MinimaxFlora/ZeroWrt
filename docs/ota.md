# OTA upgrade index

The firmware ships `luci-app-ota`, which reads a JSON index to decide "whether there is a new
version and which image to download". The index URL defaults to
`https://ota.tatalvpai.vip/ota.json`, generated and hosted by the `MinimaxFlora/Zerowrt-Website`
repository.

## 1. Index structure (schema 2)

```json
{
  "schema": 2,
  "generator": "Zerowrt-Website gen_site_data.py",
  "generated": 1796238036,
  "dist": "ZeroWrt",
  "devices": {
    "generic+efi": {
      "version": "25.12.6",
      "build_date": 1796222777,
      "target": "x86/64",
      "device": "generic",
      "label": "generic (EFI)",
      "variant": "efi",
      "file": "zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz",
      "url": "https://github.com/MinimaxFlora/ZeroWrt/releases/download/X86_64/zerowrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz",
      "sha256": "fa068f7f…",
      "size": 272952349
    },
    "generic+bios": { "...": "same as above, variant=bios" },
    "ruijie_rg-x60-new": { "...": "router device, use the key without a suffix" }
  }
}
```

Key rules:

| Image | Key |
| --- | --- |
| `*-squashfs-combined-efi.img.gz` | `<device>+efi` |
| `*-squashfs-combined.img.gz` | `<device>+bios` |
| `*-squashfs-sysupgrade.bin` / `.itb` | `<device>` |

## 2. Three-stage generation chain

```
build.sh                CI: Generate OTA index        Zerowrt-Website
ota-meta.json     →     rom/ota.json (per release) →  ota.tatalvpai.vip/ota.json
```

### 2.1 Writing `ota-meta.json` at build time

`build.sh` (with `ENABLE_OTA=y` and `package/new/luci-app-ota/tools/embed_ota_meta.py` found):

```bash
python3 "$ota_tool" --tree . --device "$device" --target "$target_dir" \
    --version "$(date +%Y%m%d)" --build-date "$CURRENT_DATE" \
    --dist-name ZeroWrt --api-url "${OTA_INDEX_URL}" \
    --emit "$PWD/ota-meta.json"
cp -f ota-meta.json "bin/targets/$target_dir/ota-meta.json"
```

```json
{ "device": "x86_64", "version": "25.12.6", "target": "x86/64", "build_date": 1796222777 }
```

The firmware also embeds a copy at `/etc/ota/build.json`; the device uses its `build_date` to decide
which version is newer.

### 2.2 CI generates `ota.json` for this release

```yaml
- name: Generate OTA index
  if: steps.prepare.outcome == 'success' && env.VERSION == 'release'
  working-directory: /builder
  continue-on-error: true
  run: |
    cp -f /builder/openwrt/ota-meta.json /builder/rom/ota-meta.json 2>/dev/null || true
    python3 "$GITHUB_WORKSPACE/ZeroWrt/zerowrt/scripts/gen_ota_index.py" \
      --dir /builder/rom \
      --tag "$RELEASE_TAG" \
      --merge "$OTA_INDEX_URL" \
      --out /builder/rom/ota.json
```

- `--dir` points at **`rom/` (the renamed artifact directory)**: the `file` in the index must equal
  the real asset name in the release (`zerowrt-*`), not the `openwrt-*` name under
  `bin/targets/...`.
- Copy `ota-meta.json` into `rom/` first; only then does the script use `device: x86_64` to generate
  `x86_64+*` keys. Otherwise it falls back to reading `profiles.json`, generates `generic+*`, and
  two sets of keys coexist in the index long term.
- `--merge` pulls entries for **other devices** from the existing index on the site; only this
  device's key is replaced.

### 2.3 Site aggregation

`Zerowrt-Website/.github/workflows/update-index.yml`:

- Triggers: `workflow_dispatch`, `repository_dispatch: types: [sync]`, and a 30-minute schedule
- `python3 tools/gen_site_data.py --out .` fetches the release list and merges each release's
  `ota.json` (or reconstructs it from `ota-meta.json` + `sha256sums.txt`), taking the newest by
  `build_date`
- A cleanup rule was added: when a release carries entries merged in from an old index, **keep only
  files that actually exist in this release** and drop the rest (otherwise the index points at
  deleted assets and produces 404 links)

After the commit, `ota.json` / `history.json` are pushed to main and published by Pages at
https://ota.tatalvpai.vip/.

## 3. How the device picks an entry

`/usr/bin/ota` builds a list of candidate keys, roughly in this order:

```
x86_64+efi, x86_64, x86,64+efi, x86,64,
<board_name>+efi, <board_name>,
x86/64+efi, x86/64, generic+efi, generic
```

Then it picks one entry from the index. **The rule is "the entry with the largest build_date among
all candidate keys"**, not the first match:

```ucode
for (let i = 0; i < length(candidates); i++) {
    const candidate = map[candidates[i]];
    if (candidate == null) continue;
    if (entry == null || candidate.build_date > entry.build_date) {
        entry = candidate;
        matched = candidates[i];
    }
}
```

> Historical pitfall: this used to `break` on the first matching key. When the index held both
> `x86_64+efi` (an old build whose URL was already 404) and `generic+efi` (a new build), the old
> entry always matched and the UI kept showing "already up to date".

Version comparison (`is_newer`):

1. Both sides have `build_date` → compare `build_date`
2. Otherwise compare the `version` string (segment by segment, numeric/alphabetic)

## 4. Automatic trigger

After a successful ZeroWrt compile (end of `build-release.yml`):

```yaml
- name: Sync kernel modules
  if: steps.compile.outcome == 'success'
  uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/openwrt_core
    event-type: sync

- name: Sync OTA index
  if: steps.compile.outcome == 'success'
  uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/Zerowrt-Website
    event-type: sync
```

`repository_dispatch` shows up in the workflow list only after about **3 minutes** (measured: HTTP
204 at t=0, run appears at t≈194s). This is not a failure and needs no extra fallback.

## 5. Verification

On the router:

```bash
ota info      # local version, build_date, candidate keys
ota check     # fetch the index and compare, watch matched_key / newer
ota download  # download in the background, ota status for progress, ota cancel to cancel
ota apply --keep 1
```

Check the index manually:

```bash
curl -fsSL https://ota.tatalvpai.vip/ota.json | head -40
```

## Common issues

| Symptom | Cause |
| --- | --- |
| Keeps showing "already up to date" | The index contains a same-device key with an older date, and the plugin is an old version (`break` on the first match) → upgrade `luci-app-ota` |
| `remote.url` 404 | The release's `ota.json` merged in old entries whose URL points at a deleted asset → the site cleanup rule drops them |
| `no_device` | The index contains none of this device's candidate keys; check `keys` in `ota info` |
| `unknown_version` | Neither side has `build_date`, and the `version` strings cannot be compared |
| Slow or failed download | Check whether `uci get ota.@ota[0].download_proxy` (default `https://gh-proxy.tatalvpai.vip`) is reachable |
| `index URL is not https` | `api_url` is not https and `allow_insecure` is not enabled |
