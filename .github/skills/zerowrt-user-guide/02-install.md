## 下载与写盘

> **用途**：回答「下哪个文件、怎么校验、怎么写盘、为什么起不来」。

### 02.1 选镜像

先确定引导方式：

| 机器 | 文件 |
| --- | --- |
| UEFI（磁盘是 GPT） | `zerowrt-<ver>-x86-64-generic-squashfs-combined-efi.img.gz` |
| 传统 BIOS / CSM | `zerowrt-<ver>-x86-64-generic-squashfs-combined.img.gz` |

判断方法：BIOS 里有 UEFI 选项、磁盘是 GPT → UEFI；只有 Legacy/CSM → 传统。
运行中的 Linux 用 `[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS`。

再确定文件系统：

| | squashfs | ext4 |
| --- | --- | --- |
| 根分区 | 只读 + overlay | 直接可写 |
| 恢复出厂 | 可以（`firstboot`） | 不行，只能重刷 |
| 推荐 | **是** | 需要可写根分区时 |

`*-rootfs.img.gz` 和 `*-kernel.bin` 是给 PVE / ESXi / 自建 GRUB 用的，不要直接 dd 到机器上。

### 02.2 校验（必做）

```sh
sha256sum -c sha256sums.txt
# 或者只校验主镜像
sha256sum zerowrt-*-combined-efi.img.gz
```

Windows 用 `certutil -hashfile <文件> SHA256` 对一下 `sha256sums.txt` 里的值。

### 02.3 写盘

Linux / macOS：

```sh
gunzip -c zerowrt-*-combined-efi.img.gz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
sync
```

Windows：**balenaEtcher** 或 **Rufus**（必须选 **DD 模式**，不要 ISO 模式）写解压后的 `.img`。

⚠️ `/dev/sdX` 是整块盘，不是分区。写错盘会丢数据且不可恢复，写之前用 `lsblk` 确认容量和型号。

### 02.4 第一次启动

1. 插盘启动，浏览器打开 <http://10.0.0.1/>
2. 账号 `root`，密码 `password` —— **立刻改**
3. 磁盘比镜像大就扩容，见 `03-first-boot.md`
4. 起不来看 `02.5`

### 02.5 起不来

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| 完全没反应、进 BIOS 后找不到启动项 | 引导方式不对 | 换另一个镜像（`-efi` ↔ `combined`）重写 |
| 卡在 GRUB 提示符 | 写到了分区而不是整盘，或没 `sync` | 重写到整盘，写完 `sync` |
| 能启动但没有 LuCI | 浏览器走了代理 | 关闭代理或用无痕窗口访问 `10.0.0.1` |
| 启动后反复重启 | 内存/磁盘故障，或写盘损坏 | 重新校验并重写 |

### 02.6 没有 U 盘怎么办

已经在跑 Linux 的机器可以直接写：

```sh
gunzip -c zerowrt-*.img.gz | sudo dd of=/dev/nvme0n1 bs=4M status=progress conv=fsync
```

或者在 PVE 里用 `rootfs.img.gz` + `kernel.bin` 手工建 VM，开机参数加 `console=ttyS0`。
