# 项目框架与约束

本文件是仓库唯一的架构规范。发生取舍时，依次优先保证正确性、简单性、可维护性、可复现性、扩展性和代码复用。

## 零警告是硬性要求

每次修改或升级依赖时，发现任何警告都必须立即定位来源、修复并重跑原命令。求值、构建、静态检查和运行时验收中的警告均阻止交付。禁止通过过滤日志、关闭检查或禁用功能消除警告。上游问题暂时无法修复时，记录触发命令、来源和阻塞原因，明确标为未解决。

本地验证使用 `--option abort-on-warn true` 将 Nix 求值警告视为错误。定位时追加 `--show-trace --option eval-cache false`。其他工具的警告仍需检查原始输出。GitHub 不自动执行构建测试；保留本地 Flake checks 和下文的验证流程。

## 合并到主分支的门槛

只有完善且可运行的修改才允许合并：目标提交必须通过本地源码检查、实际构建和受影响关键功能的运行验收，并在 PR 中记录命令与结果。仅求值通过、命中旧缓存、关闭 CI 或生成更新 PR 都不算验收完成。有未解决错误、警告、依赖缺失或关键功能未验证时，保持 PR 未合并。仓库禁止自动合并，必须由维护者明确确认当前提交可合并。

## 依赖方向

`flake.nix` 读取 `settings.nix` 和各机的 `hosts/<name>/host.nix`，通过原生 `nixosSystem` 声明主机。每台机器的 `default.nix` 显式选择系统模块、硬件和用户应用。系统模块可通过 Home Manager 接入配套用户功能。

| 位置 | 负责什么 |
|---|---|
| `hosts/<name>/` | 主机组合、硬件、引导、磁盘、性能、输出布局、私有服务接线 |
| `system/` | 需要系统权限的功能、服务、登录环境、系统包和 HM 集成 |
| `home/` | 用户软件、应用设置、会话、终端、编辑器与开发工作流 |
| `settings.nix` | 跨模块共享的用户身份、偏好、主题和包策略 |
| `flake/` | 仓库检查、临时开发环境 |
| `lib/` | 多个模块共用的纯构造函数；不接线系统选项 |
| `assets/` | 配置直接引用的小型静态资源 |
| `secrets/` | SOPS 密文，收件人和匹配规则由 `.sops.yaml` 管理 |

共享层不得导入具体主机、根据主机名选择硬件行为或读取宿主环境决定配置。优先使用模块已有的 `config` 和 `pkgs`。通过 `userConfig` 和 `hostConfig` 传递共享数据和主机事实，运行路径从家目录或主机参数派生。

## 修改功能

1. 确定使用范围。所有主机都需要的配置放在基础层，可选功能由主机显式导入。纯用户应用可以直接导入 HM 模块。
2. 先检查锁定版本的原生 `programs.*`、`services.*` 和默认值。已有模块负责安装时避免重复列包。系统救援与用户配置等确需双重声明的场景，在实现处说明理由。
3. 让功能管理自己的依赖、权限、服务、配置文件和用户接线。独立可选的功能分别导入。删除功能时一起检查快捷键、默认应用、端口、用户组、秘密引用和检查项，保留用户数据。
4. 仅在多个消费者共用同一策略时提取共享数据。优先显式导入和静态声明。避免目录扫描、纯转发层和统一开关框架。自定义选项、脚本、覆盖及补丁须有明确用途，在实现处说明必要条件与退出条件。
5. 保持文件围绕实际职责组织。新增独立功能时再建文件，不按行数拆分。修改模块边界时同步更新本规范及相关检查。

### 功能组合

| 选择 | 接入位置与边界 |
|---|---|
| 基础 | `system/base.nix` 接入 `home/base.nix`，提供网络、用户、Nix、终端和 Git。NetworkManager 默认启用，可由主机覆盖 |
| 桌面 | `system/desktop.nix` 接入 `home/desktop/`。登录环境与合成器的输入法变量分别验证，保留 GTK 和容器兼容行为 |
| 开发 | `system/development.nix` 接入 `home/development.nix`，提供通用命令行开发工具与 Nixvim；低频语言工具链由各项目提供。VSCode 和 Zed 由主机单独选择 |
| 容器与兼容库 | `system/containers.nix` 和 `system/nix-ld.nix` 分别选择。AppImage 随桌面启用 |
| 下载缓存 | `system/nix-cache.nix` 管理 selector4nix、镜像、可信公钥和传输策略。基础组合保留官方缓存 |
| 代理 | 由主机分别接入 `system/proxy/mihomo.nix`、`sub-store.nix` 和运行时秘密。两个服务独立启动，TUI 可脱离桌面。面板入口与快捷键由桌面侧选择 |

普通桌面软件放在 `home/packages.nix`，通用 CLI 放在 `home/terminal/shell-utils.nix`，系统救援工具放在 `system/packages.nix`。编辑器各自管理扩展和语言适配，`home/editors/languages.nix` 维护共用工具与 nixd 补全。项目专属编译器和依赖由项目 Flake 锁定，临时扩展用 `flake/devshell.nix`。

## 新增主机

1. 创建 `hosts/<name>/host.nix`，定义主机名、平台、唯一 hostId、安装时的 stateVersion 和实际运行路径。核对用户、密钥和存储布局。系统与 HM 的 stateVersion 分别记录安装历史，升级时保持原值。
2. 在目标机器生成硬件配置。在 `default.nix` 从基础模块开始，接入本机引导和硬件，再按需选择功能。不要继承 OMEN 的 EC 写入、PCI 地址、磁盘 UUID、显示器和私有代理。
3. 在 `flake.nix` 显式添加该机输出，传入对应的 `inputs`、`userConfig` 和 `hostConfig`。保留 HM 的 `useGlobalPkgs` 和 `useUserPackages`，按需添加主机专属 HM 导入。
4. 检查该平台的依赖、密文收件人和验证目标。只有实际出现重复时才提取公共构造函数。

例如，无桌面开发机可以在主机入口选择以下共享模块，另行导入目标机硬件与引导。

```nix
imports = [
  ../../system/base.nix
  ../../system/development.nix
];
```

## 安全与可复现性

- 明文秘密、订阅、节点缓存和私钥不得进入 Git、Nix Store 或日志。密码在创建用户前解密，age 私钥必须在早期启动阶段可达。运行时文件使用字符串路径、SOPS 模板或 systemd 凭据传递。
- Mihomo 私有配置由用户维护在 `~/.config/mihomo/manual.yaml`，权限为 `0600`，独立加密备份。仓库只保留公开示例。保留服务隔离、受限日志及订阅缓存路径。固定规则通过 revision、哈希和 `linkFarm` 管理。
- 系统与 HM 共用主包集。变更上游独立包集前核对缓存命中和构建代价。将依赖升级与结构调整分开，重构不改锁文件。
- 保留硬件断言、回滚入口和快照策略。涉及密码、引导、内核、GPU、EC 或网络的变化须有独立恢复方案。未经授权不切换系统、重启服务或推送提交。

## 验证修改

在仓库根目录执行以下检查。新路径须先纳入 Git 可见范围，可用 `git add -N -- <路径>`。

```bash
git diff --check
git diff --cached --check
python3 scripts/check-architecture.py
nix fmt -- --fail-on-change
nix flake check --no-build --no-write-lock-file --option abort-on-warn true
nix build .#nixosConfigurations.omen.config.system.build.toplevel --dry-run --no-link --no-write-lock-file --option abort-on-warn true
```

将示例中的主机名替换为受影响的目标。修改共享层时同时核对完整主机和相关精简组合。比较系统与用户包、服务依赖、权限和生成配置。硬件生成文件豁免格式化和源码 lint，仍须参与主机求值。

`--no-build` 仅求值。执行具体检查可用 `nix build .#checks.x86_64-linux.managed-proxy-config --no-link --no-write-lock-file --option abort-on-warn true`，完整检查使用 `nix flake check --no-write-lock-file --option abort-on-warn true`。先审查构建计划，大规模编译需单独授权。

部署前构建受影响的系统。实机验收按修改范围检查登录、硬件、DNS、TUN、订阅恢复和缓存下载。提交按独立功能组织，明确记录未验证项。

## 个人主机的可靠性

- 原生机制优先；只为实际需求增加服务、选项或配置组合，不预先建立通用容灾框架。
- 非必要外设缺失不能阻止基本登录；显示器策略须保留安全默认值，并验证热插拔和锁屏。
- 保留 TTY、已知可用的 NixOS 代际及 Live USB 恢复路径。静态检查不能替代受影响功能的实机验收。
