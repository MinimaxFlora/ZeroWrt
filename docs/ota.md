# OTA 升级索引

固件里内置 `luci-app-ota`，它读一份 JSON 索引来判断"有没有新版本、该下哪个镜像"。
索引地址默认 `https://ota.tatalvpai.vip/ota.json`，由 `MinimaxFlora/Zerowrt-Website`
这个仓库生成并托管。

## 1. 索引结构（schema 2）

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
    "generic+bios": { "...": "同上, variant=bios" },
    "ruijie_rg-x60-new": { "...": "路由器类设备，用不带后缀的键" }
  }
}
```

键的规则：

| 镜像 | 键 |
| --- | --- |
| `*-squashfs-combined-efi.img.gz` | `<device>+efi` |
| `*-squashfs-combined.img.gz` | `<device>+bios` |
| `*-squashfs-sysupgrade.bin` / `.itb` | `<device>` |

## 2. 三段生成链路

```
build.sh                CI: Generate OTA index        Zerowrt-Website
ota-meta.json     →     rom/ota.json (per release) →  ota.tatalvpai.vip/ota.json
```

### 2.1 构建时写 `ota-meta.json`

`build.sh`（`ENABLE_OTA=y` 且找到 `package/new/luci-app-ota/tools/embed_ota_meta.py`）：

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

firmware 内部也会嵌一份到 `/etc/ota/build.json`，设备端就是靠它的 `build_date` 判断新旧。

### 2.2 CI 生成本次 release 的 `ota.json`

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

- `--dir` 指向 **`rom/`（改名后的产物目录）**：索引里的 `file` 必须等于 release 里真实的
  资产名（`zerowrt-*`），不能是 `bin/targets/...` 里的 `openwrt-*`。
- 先把 `ota-meta.json` 拷进 `rom/`，脚本才会用 `device: x86_64` 生成 `x86_64+*` 键；
  否则会退回读 `profiles.json`，生成 `generic+*`，导致索引里长期存在两套键。
- `--merge` 把站上已有索引里**其它设备**的条目并进来，只替换本设备的键。

### 2.3 站点汇总

`Zerowrt-Website/.github/workflows/update-index.yml`：

- 触发：`workflow_dispatch`、`repository_dispatch: types: [sync]`、每 30 分钟定时
- `python3 tools/gen_site_data.py --out .` 拉取 release 列表，合并每个 release 的 `ota.json`
  （或从 `ota-meta.json` + `sha256sums.txt` 还原），按 `build_date` 取最新
- 新增一条清洗规则：release 里带了从旧索引合并进来的条目时，**只保留本 release 真实
  存在的文件**，其余丢弃（否则会出现指向已删除资产的 404 链接）

提交后 `ota.json` / `history.json` 推到 main，由 Pages 发布到 https://ota.tatalvpai.vip/。

## 3. 设备端如何选条目

`/usr/bin/ota` 会构造一串候选键，顺序大致是：

```
x86_64+efi, x86_64, x86,64+efi, x86,64,
<board_name>+efi, <board_name>,
x86/64+efi, x86/64, generic+efi, generic
```

然后在索引里挑一条。**规则是"所有候选键里 build_date 最大的那条"**，不是第一个命中的：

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

> 历史坑：以前是 `break` 在第一个命中的键上。索引里同时存在 `x86_64+efi`（旧构建，
> URL 已 404）和 `generic+efi`（新构建）时，永远命中旧的那条，界面就一直是"已是最新版本"。

版本比较（`is_newer`）：

1. 两边都有 `build_date` → 比 `build_date`
2. 否则比 `version` 字符串（按数字/字符分段比较）

## 4. 自动触发

ZeroWrt 编译成功后（`build-release.yml` 末尾）：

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

`repository_dispatch` 大约是**3 分钟后**才会在工作流列表里出现（实测：t=0 返回 204，
t≈194s 出现运行），不是失败，也不需要额外兜底。

## 5. 验证

在路由器上：

```bash
ota info      # 本机版本、build_date、候选键
ota check     # 拉索引并比较，关注 matched_key / newer
ota download  # 后台下载，ota status 看进度，ota cancel 取消
ota apply --keep 1
```

手工核对索引：

```bash
curl -fsSL https://ota.tatalvpai.vip/ota.json | head -40
```

## 常见问题

| 现象 | 原因 |
| --- | --- |
| 一直显示"已是最新版本" | 索引里存在更新日期更早的同设备键，且插件是旧版（`break` 在第一个命中）→ 升级 `luci-app-ota` |
| `remote.url` 404 | release 的 `ota.json` 里合并进了旧条目，URL 指向已删除资产 → 站点清洗规则会丢掉 |
| `no_device` | 索引里没有本机的任何候选键，核对 `ota info` 里的 `keys` |
| `unknown_version` | 两边都没有 `build_date`，且 `version` 无法比较 |
| 下载很慢/失败 | 检查 `uci get ota.@ota[0].download_proxy`（默认 `https://gh-proxy.tatalvpai.vip`）是否可用 |
| `index URL is not https` | `api_url` 不是 https 且没有开 `allow_insecure` |
