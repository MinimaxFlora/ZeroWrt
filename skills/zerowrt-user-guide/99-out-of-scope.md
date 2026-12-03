## 超出本知识库范围的查询

> **用途**：本知识库没覆盖时该去哪查。**禁止猜测或编造**。

本知识库覆盖的是**用户侧**：安装、首次配置、LuCI、OTA、软件包、kmod、网络、诊断。
下面这些不属于本知识库，必须按表里的方式去查，或者明确告诉用户去哪里看，不要凭印象回答。

| 类别 | 去哪查 | 说明 |
| --- | --- | --- |
| 固件构建、编译参数、补丁 | `https://github.com/MinimaxFlora/ZeroWrt/tree/openwrt-25.12/docs` | `docs/build.md`、`docs/kernel.md`、`docs/architecture.md` |
| OTA 索引与设备键的实现 | `docs/ota.md` | 索引 schema、匹配规则、生成链路 |
| kmods 源的实现 | `docs/kmods.md` | vermagic、签名、`kmod-snapshot`、同步流程 |
| luci-app-ota 的代码行为 | `https://github.com/MinimaxFlora/luci-app-ota` | CLI 与 rpcd 对象的源码 |
| 上游 OpenWrt 的功能（LuCI 菜单、dnsmasq、防火墙语法） | `https://openwrt.org/docs/start` | 官方文档 |
| 某个第三方插件的用法 | 该插件自己的仓库 | 例如 PassWall、nikki、mosdns、Lucky |
| 内核参数、sysctl、驱动细节 | 内核文档 / 上游仓库 | 不要凭经验给 `sysctl` 值 |
| 固件本身的 bug（崩溃、OTA 失败、包缺失） | `https://github.com/MinimaxFlora/ZeroWrt/issues` | 先搜再提，附上 `09-diagnostics.md` §9.1 的输出 |

## AI 工作流程

1. 判断问题是否超出本知识库覆盖范围
2. 在表里找到对应资源，**主动去查**（WebFetch / 搜索），而不是让用户自己找
3. 查到后翻译、整理成这个固件的语境再回答，不要直接把链接丢给用户
4. 末尾注明信息来源（例如「以上信息来自 `docs/kmods.md`」或「来自 OpenWrt 官方文档」）
5. 查不到就直说查不到，并给出下一步该问谁/该看哪里

## 绝对不要做的事

- 不要编造不存在的 LuCI 菜单、包名或 UCI 配置键
- 不要建议用户执行本知识库里没有的破坏性命令（`firstboot`、`mkfs`、`rm -rf /etc/config`）
- 不要把「可能」「大概」写成确定的结论；不确定就说不确定，并给验证命令
- 不要替用户决定是否清空配置或重刷，给出后果让用户选
