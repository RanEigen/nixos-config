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

已知未解决项：Rime 的可变 `LTS` 模型资产已被上游替换，当前固定哈希与重新下载的内容不一致。命中旧缓存的构建成功不代表干净环境可复现；尚未更新模型来源或哈希，本地完整检查仍可能在此失败。
