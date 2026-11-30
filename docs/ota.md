# OTA 升级索引

固件里内置 `luci-app-ota`，它读一份 JSON 索引来判断"有没有新版本、该下哪个镜像"。

## 索引结构（schema 2）

`ota.json`：

```json
{
  "schema": 2,
  "generator": "ZeroWrt gen_ota_index.py",
  "generated": 1795995497,
  "dist": "ZeroWrt",
  "devices": {
    "x86_64+efi": {
      "version": "25.12.6",
      "build_date": 1795995453,
      "target": "x86/64",
      "device": "x86_64",
      "label": "ZeroWrt x86_64 (EFI)",
      "variant": "efi",
      "file": "zerowrt-x86-64-generic-squashfs-combined-efi.img.gz",
      "url": "https://github.com/MinimaxFlora/ZeroWrt/releases/download/X86_64/zerowrt-x86-64-generic-squashfs-combined-efi.img.gz",
      "sha256": "cc8f53ca…",
      "size": 278098034
    },
    "x86_64+bios": { "...": "同上, variant=bios" }
  }
}
```

- x86 会出 `x86_64+efi` 和 `x86_64+bios` 两条（分别对应 `*-squashfs-combined-efi.img.gz`
  和 `*-squashfs-combined.img.gz`）
- 路由器类设备（`*-squashfs-sysupgrade.bin/.itb`）用不带后缀的 `<device>` 键
- `--merge` 会把已有索引里**其它设备**的条目保留下来，只替换本设备（`device` 和
  `device+*`）的键

## 生成

CI 里的步骤：

```yaml
- name: Generate OTA index
  run: |
    python3 "$GITHUB_WORKSPACE/ZeroWrt/zerowrt/scripts/gen_ota_index.py" \
      --dir /builder/rom \
      --tag "$RELEASE_TAG" \
      --merge "$OTA_INDEX_URL" \
      --out /builder/rom/ota.json
```

注意 `--dir` 指向 **`rom/`（已改名的产物目录）**，不是 `bin/targets/x86/64`：
索引里的 `file` 必须等于 release 里真实的资产名（`zerowrt-*`）。

脚本找设备信息的方式（按优先级）：

1. `ota-meta.json` / `.ota-meta.json`（`--dir` 里）
2. `profiles.json`（`--dir` 里，OpenWrt 自动生成）

所以 `Prepare firmware files` 会把 `profiles.json` 一起拷进 `rom/`。

本地生成：

```bash
python3 zerowrt/scripts/gen_ota_index.py \
  --dir bin/targets/x86/64 \
  --tag X86_64 \
  --merge https://ota.tatalvpai.vip/ota.json \
  --out bin/targets/x86/64/ota.json
```

## `ota-meta.json`

`build.sh` 在构建结束、如果 `ENABLE_OTA=y` 且找到了
`package/new/luci-app-ota/tools/embed_ota_meta.py`，会生成一份：

```json
{
  "device": "x86_64",
  "version": "25.12.6",
  "target": "x86/64",
  "build_date": 1795995453,
  "label": "ZeroWrt x86_64"
}
```

然后复制到 `bin/targets/<target>/ota-meta.json`，随镜像一起进 `rom/`
（firmware 内部也会嵌一份，供设备端自己判断版本）。

## 发布

`ota.json` 和镜像一起上传到 release `X86_64`。`luci-app-ota` 的默认索引地址是
`https://ota.tatalvpai.vip/ota.json`——那是另一套分发，和 GitHub release 的资产名必须对得上。

## 常见问题

| 现象 | 原因 |
| --- | --- |
| `error: no device metadata and no profiles.json found` | `--dir` 里既没有 `ota-meta.json` 也没有 `profiles.json` |
| 索引里的 `url` 404 | `--dir` 指向了未改名的 `bin/targets/...`，`file` 是 `openwrt-*` 而资产是 `zerowrt-*` |
| `python3: can't open file .../gen_ota_index.py` | `/builder` 是挂载盘，仓库在 `$GITHUB_WORKSPACE`，要用绝对路径 |
