# 配置审查（2026-11-15）

## 范围与修复

审查系统、主机、Home Manager、Flake/CI、overlay、仓库检查脚本及设备诊断脚本；不解密秘密、不改磁盘、不切换系统。已有未提交改动保留。

- Rime：`default.custom.yaml` 的 translator 字段未被方案继承，改为直接补丁到 `rime_ice.custom.yaml`；删除无效的全局 processors 覆盖，保留雾凇自己的处理器。
- Rime：`import_tables` 不递归展开，扩展词典显式引用雾凇基础词库；新增隔离部署检查，验证全拼、双拼、用户词典名、英文翻译器、万象设置和词条格式。更正“函数”“命令行”的拼音。
- Shell/架构门禁：检查脚本仍要求旧版八个缩写、只允许两个函数，且误判 `config/default.nix` 数据聚合入口。按现有代码行为修复检查与文档，并对所有自定义 Fish 函数做语法检查。
- Noctalia：启动器图片使用保留 Nix 路径依赖的插值，避免和旧 Fastfetch 配置一样失去 store 引用。
- 应用：Yazi `manager` 改为 `mgr`；Starship 格式中 `$go` 改为 `$golang`；默认浏览器 desktop ID 改为实际安装的 `google-chrome.desktop`。
- XDG 用户目录：相对路径导致 `xdg-user-dir DOWNLOAD`/`DOCUMENTS` 回退到家目录，改为由配置的 homeDirectory 派生绝对路径，并加入实际命令检查；不移动用户文件。
- Neovim：读取 `fcitx5-remote` 输出时不能用 `[0]`，改为去除换行后比较，增加可执行文件检查并顺序执行状态切换，避免异步关闭和恢复之间的竞态。
- 缓存：selector4nix 使用 `overwrite`；删除已被覆盖的直接缓存列表，只在 selector 上游配置中维护地址。TLS 校验保持开启。
- 修复手写 Nix 源码的 statix 警告；不改生成的硬件配置。

## 保留的风险与后续验证

- NJU 上游曾出现证书过期错误；2026-11-27 已验证 TLS 证书链有效且 `nix-cache-info` 返回 HTTP 200，故重新加入 selector4nix 并设为首选源。继续保留 TLS 校验，缓存错误不当作未命中处理。
- `overwrite` 使 selector 成为缓存访问的单点。服务不可用时，可临时在重建命令中显式指定官方 substituter 排障，而不是关闭证书校验。
- `modules/virtualisation.nix` 配置第三方 Docker 镜像，未强制仅按 digest 使用；拉取 tag 时需信任镜像站。是否禁用或限制镜像需要用户决定。
- 用户属于 `input` 组，允许读取输入设备；`wheel` 和当前用户属于 Nix trusted-users，有较高权限。这些现有权限未擅自更改。
- 万象使用固定哈希，但下载地址是可移动的 `LTS` release。上游替换资产后重新下载会哈希失败，需要审阅新版本后更新哈希，不能无验证接受新内容。
- `docs/troubleshooting/fix-password.sh` 是旧事故恢复脚本，包含固定 store 路径和已经过时的自调用路径，不适合作为当前通用恢复工具；不要直接运行。
- Noctalia GUI 状态中未加载的 monitor/mpvpaper 引用已按用户要求清理；清理前备份为 `~/.local/state/noctalia/settings.toml.before-ux-cleanup-20261127`，校验无警告并已重载配置。
- 系统构建和 Rime 部署不等于硬件与桌面运行时验收；切换后仍需验证词频、实际候选、输入法重部署、锁屏、截图/共享屏幕和内核专属服务。
- Rime 学习数据库只留在运行时用户目录，不恢复已按要求删除的仓库快照。用户数据和秘密私钥仍需要外部备份。

验证结果以本次会话返回的命令结果为准；本记录不宣称完整消除了所有缺陷。
