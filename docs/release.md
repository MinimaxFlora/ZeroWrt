# 发布

## 产物清单

推送到 release（tag 默认 `X86_64`，snapshot 是 `X86_64-snapshot`）：

```
zerowrt-x86-64-generic-squashfs-combined-efi.img.gz    主推, UEFI 引导 + squashfs
zerowrt-x86-64-generic-squashfs-combined.img.gz        legacy BIOS + squashfs
zerowrt-x86-64-generic-squashfs-rootfs.img.gz          只有 rootfs
zerowrt-x86-64-generic-ext4-combined-efi.img.gz        UEFI + ext4
zerowrt-x86-64-generic-ext4-combined.img.gz            legacy BIOS + ext4
zerowrt-x86-64-generic-ext4-rootfs.img.gz              只有 rootfs
zerowrt-x86-64-generic-kernel.bin                      裸内核（PXE / 自定义引导）
zerowrt-x86-64-generic.manifest                        包清单
build.config                                           OpenWrt .config
profiles.json                                          设备/镜像元数据
sha256sums.txt                                         镜像哈希
ota.json                                               OTA 索引（schema 2）
ota-meta.json                                          本次构建的版本元信息
```

## 命名规则

OpenWrt 产出的是 `openwrt-25.12.6-x86-64-generic-*`，workflow 的
`Prepare firmware files` 会去掉 `openwrt-<版本>-` 前缀并加 `zerowrt-`：

```
openwrt-25.12.6-x86-64-generic-squashfs-combined-efi.img.gz
        └──────┬──────┘
               ↓ 去掉
        x86-64-generic-squashfs-combined-efi.img.gz
               ↓ 加前缀
zerowrt-x86-64-generic-squashfs-combined-efi.img.gz
```

这样 release notes 里的安装命令、OTA 索引里的文件名、历史版本三者一致。

## 发布流程（workflow）

```
Compile OpenWrt
  ↓
Prepare firmware files     # 改名 + 收 manifest/build.config/profiles.json + sha256sums.txt
  ↓
Generate OTA index         # gen_ota_index.py --dir rom --merge $OTA_INDEX_URL
  ↓
Create release notes       # info/release-body.md
  ↓
Upload package build logs  # always, 便于排错
  ↓
Upload artifact            # rom/* + info/*
  ↓
ncipollo/release-action    # replacesArtifacts: true（同名覆盖）
```

## 安装（写盘）

```bash
gunzip -c zerowrt-x86-64-generic-squashfs-combined-efi.img.gz \
  | sudo dd of=/dev/sdX bs=4M status=progress
```

- UEFI 机器用 `-efi` 那个，`-combined` 是 legacy BIOS
- 校验用附件里的 `sha256sums.txt`

## 默认登录

- 地址：`http://10.0.0.1`（`LAN` 参数可以改）
- root 密码：`password`（`ROOT_PASSWORD` 参数可以改）
- **刷完请立刻改密码**

## 版本与 tag

| 输入 | 行为 |
| --- | --- |
| `version=release` | 源码用最新 `v25.12.x` tag，release tag 默认 `X86_64` |
| `version=snapshot-25.12` | 源码用 `openwrt-25.12` 分支，release tag 默认 `X86_64-snapshot` |
| `release_tag` 非空 | 覆盖上面的默认值 |

构建脚本还会把 `source_rev`（`git describe`）写进 release notes，方便对照源码版本。

## 定时构建

```yaml
schedule:
  - cron: '0 18 * * 5'    # 每周五 18:00 UTC = 周六 02:00 北京时间
```

## 回滚

`replacesArtifacts: true` 意味着相同文件名的资产会被覆盖，历史镜像不会保留。
需要保留历史的话，用 `release_tag` 指定不同的 tag（比如带日期）。

## kmod-snapshot（内核模块）

固件之外还会发布一个固定的滚动 release：

```
tag:  kmod-snapshot          （prerelease，每次覆盖）
asset: x86_64-<内核版本>-<vermagic>-r1.tar.gz
```

里面是本次构建的 `bin/targets/x86/64/packages` 目录（补了 rtl88xx 固件包后用 `kmod-sign`
重新签名过索引），由 [openwrt_core](https://github.com/MinimaxFlora/openwrt_core) 同步成
<https://kmod.tatalvpai.vip/>。细节见 [`kmods.md`](kmods.md)。

## 构建完成后的自动触发

两个 `peter-evans/repository-dispatch` 步骤（`secrets.workflow_token`）：

```yaml
- uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/openwrt_core     # kmods 同步
    event-type: sync

- uses: peter-evans/repository-dispatch@main
  with:
    token: ${{ secrets.workflow_token }}
    repository: MinimaxFlora/Zerowrt-Website  # OTA 索引刷新
    event-type: sync
```

> `repository_dispatch` 大约 **3 分钟**后才会在工作流列表里出现（API 立刻返回 204），
> 不是失败，也不需要加兜底轮询。
