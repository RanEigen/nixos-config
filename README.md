# NixOS 配置

主机选择功能，模块管理依赖，应用维护自己的设置。修改前阅读 [项目框架与约束](STANDARDS.md)。

| 要修改的内容 | 入口 |
|---|---|
| Flake 输出、依赖和检查 | [flake.nix](flake.nix) · [flake/](flake/) |
| OMEN 的功能组合与硬件 | [主机入口](hosts/omen/default.nix) · [主机参数](hosts/omen/host.nix) |
| 共享用户身份、偏好和包策略 | [settings.nix](settings.nix) |
| 系统服务和基础工具 | [system/](system/) |
| 用户应用、终端和编辑器 | [home/](home/) |

[新增或删除功能](STANDARDS.md#修改功能) · [新增主机](STANDARDS.md#新增主机) · [验证修改](STANDARDS.md#验证修改)

## 验证方式

构建与测试在本地执行，步骤见[验证修改](STANDARDS.md#验证修改)。GitHub 自动 CI 已停用；上游版本提醒工作流保留，它不执行构建或修改配置。

只有本地检查、实际构建和关键功能运行验收均完成的提交才可合并，不能用关闭 CI 或旧缓存代替验证；具体要求见[合并门槛](STANDARDS.md#合并到主分支的门槛)。仓库不自动合并 PR。

## Rime 模型更新

模型按 GitHub 发布资产 ID 和 SHA-256 固定，而不是直接下载可变的 `LTS` 文件名。每天的轻量更新任务仅读取官方发布元数据，并在资产变化时自动创建更新 PR；不会下载大模型、执行 CI、审批或合并 PR。手动检查或生成同样的候选可运行：

```bash
python3 scripts/test-update-rime-model.py
python3 scripts/update-rime-model.py --check
python3 scripts/update-rime-model.py
```

更新 PR 必须在本地完成模型下载／哈希校验、Rime 部署与输入转换测试和受影响配置的构建后，才能人工合并。若上游删除旧资产，固定 ID 也会返回 404；更新任务会提出新候选，不会静默接受不同内容。GitHub Actions 只获得创建候选 PR 所需权限，工作流不请求自动审批或合并。
