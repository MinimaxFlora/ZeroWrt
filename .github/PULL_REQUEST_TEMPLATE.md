## 这个 PR 做了什么

<!-- 一句话说明 -->

## 类型

- [ ] 修 bug
- [ ] 新功能（设备 / 软件包 / 开关）
- [ ] 文档
- [ ] CI / 依赖升级

## 影响范围

- [ ] `zerowrt/build.sh`
- [ ] `zerowrt/scripts/*`
- [ ] `zerowrt/patch/**`（内核 / 通用 / 包补丁）
- [ ] `zerowrt/25-config-*`
- [ ] `.github/workflows/**`
- [ ] `docs/**`

## 自查清单

- [ ] `bash -n zerowrt/build.sh` 和改到的每个 `scripts/*.sh` 都通过
- [ ] 如果改了 `.github/workflows/**`，YAML 能被 `yaml.safe_load` 解析
- [ ] 如果动了 `zerowrt/build.sh` / `zerowrt/scripts/**`，记得**同步重建 `openwrt_caches`
      的工具链缓存**（缓存内容和脚本必须一致）
- [ ] 如果改了补丁，说明它在哪个内核版本上验证过（本项目是 **linux 6.12**）
- [ ] 没有把 `private-key.pem` / 任何密钥内容贴进 PR

## 验证方式

<!-- 本地跑了哪条命令、CI 跑了哪个 run、结果如何 -->
