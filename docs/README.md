# docs

ZeroWrt 的文档。**如果你是 AI 工具，请先读 [`ai-quickstart.md`](ai-quickstart.md)** ——
它用最短的篇幅给出仓库全貌、构建链路和所有硬约束。

| 文档 | 内容 |
| --- | --- |
| [`ai-quickstart.md`](ai-quickstart.md) | 给 AI / 新人的 5 分钟入口：结构、流程、约束、常见坑 |
| [`architecture.md`](architecture.md) | 构建流程逐步拆解、每个脚本做什么、配置文件怎么合并 |
| [`build.md`](build.md) | 所有环境变量 / 参数、设备表、本地与 CI 构建方式 |
| [`kernel.md`](kernel.md) | 内核补丁（BBRv3 / LRNG / BTF）、应用顺序、olddefconfig hook、clang 内核 |
| [`toolchain-cache.md`](toolchain-cache.md) | `openwrt_caches` 仓库、缓存生成与使用、命名规则、顺序要求 |
| [`ota.md`](ota.md) | `ota.json` 结构、`gen_ota_index.py`、设备键匹配规则、OTA 全链路 |
| [`kmods.md`](kmods.md) | 自建 kmods 源：vermagic、`kmod-sign`、`kmod-snapshot`、同步站点、固件接入 |
| [`../.github/skills/flash-firmware/`](../.github/skills/flash-firmware/SKILL.md) | **给 AI agent 的刷写技能**：选镜像、校验、写盘、OTA、刷完自检 |
| [`../.github/skills/zerowrt-user-guide/`](../.github/skills/zerowrt-user-guide/SKILL.md) | **给 AI agent 的用户指南**：安装、首次配置、OTA、软件源、kmod、网络、排错 |
| [`firewall4.md`](firewall4.md) | Firewall4 增强补丁（fullcone / bcm-fullcone / 自定义 nft） |
| [`troubleshooting.md`](troubleshooting.md) | 已知失败模式与结论（kconfig 交互提问、gcc16、clang、`IGNORE_ERRORS`…） |
| [`release.md`](release.md) | release 产物清单、镜像命名、发布流程、OTA 索引发布 |

## 维护约定

- 改了行为就改对应的文档，同一次提交里完成
- 文档里的命令要能直接复制运行
- 结论性的话尽量附上**证据**（日志片段、验证命令），方便后来者判断是否仍然成立
