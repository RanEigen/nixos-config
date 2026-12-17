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
