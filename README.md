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

## Zed 项目环境与内置终端

项目使用自己的 Flake 和锁文件。需要在同一个已运行的 Zed 实例中打开不同环境的项目时，
由项目自行创建内容为 `use flake` 的 `.envrc`，审查后在项目目录运行 `direnv allow`，
再打开 Zed。模板仍只复制 `flake.nix`，不会自动创建或授权 `.envrc`。
`nix develop --command zeditor .` 可用于全新 Zed 进程，但已有实例复用新窗口时不能
据此认定进程环境已隔离；使用项目 direnv，或原生 `--user-data-dir` 独立实例。
Zed 内置终端固定使用非登录的交互式 Fish，不采用 `nix develop` 可能导出的
非交互 Bash；后者不能正确渲染 Starship 的 Bash 提示符转义符。
`zed-terminal` check 使用真实 PTY 验证生成的 shell 配置、Starship 渲染和项目 PATH 优先级。

如果从已经加载其他目录 direnv 的自动化进程启动验收，必须先卸载或清理那个父目录的
direnv 状态，否则新终端的 hook 可能把项目 PATH 恢复成旧环境。
正常交互终端切换目录时让 direnv 自行完成卸载；不要全局禁用 direnv 或硬编码项目解释器。
可在 Zed 内置终端用 `status fish-path`、`command -v python` 和 `python --version`
核对实际 shell 及项目解释器。CLI 测试通过不代替断点、预览和窗口交互的 GUI 验收。

低频语言（Haskell、Julia、R、OCaml、Zig）的编译器、语言服务器与编辑器适配由各项目提供；系统不再全局安装相应工具。C/C++、Rust、Go、Fortran 等现有开发支持保持不变。

## Rime 模型更新

模型按 GitHub 发布资产 ID 和 SHA-256 固定，而不是直接下载可变的 `LTS` 文件名。每天的轻量更新任务仅读取官方发布元数据，并在资产变化时自动创建更新 PR；不会下载大模型、执行 CI、审批或合并 PR。手动检查或生成同样的候选可运行：

```bash
python3 scripts/test-update-rime-model.py
python3 scripts/update-rime-model.py --check
python3 scripts/update-rime-model.py
```

更新 PR 必须在本地完成模型下载／哈希校验、Rime 部署与输入转换测试和受影响配置的构建后，才能人工合并。若上游删除旧资产，固定 ID 也会返回 404；更新任务会提出新候选，不会静默接受不同内容。GitHub Actions 只获得创建候选 PR 所需权限，工作流不请求自动审批或合并。

## Fcitx5 排障与备用检查

Fcitx 由系统模块安装的 XDG 自动启动项启动，Umbriel 不再重复启动。
中英切换键在 Fcitx 配置中写作 `Control+space`（不是 `Ctrl+space`），
左 Shift 保留临时切换；单一分组不重复绑定分组切换键。
`fcitx5-config` check 使用 Fcitx 自身解析器核对实际生成配置，并反向测试错误键名、
未知选项及冲突分组快捷键。系统、Qt5/Qt6 和 GTK 前端由原生模块管理，不手工替换 WPS 的定制 Qt 插件。
Rime 的共享数据优先使用雾凇，通用数据只作补充；部署及转换检查直接使用实际安装的
Fcitx-Rime 数据目录，避免测试目录与运行环境的同名双拼方案优先级不同。
Home Manager 激活时会让既有 `sync/<设备>/*.yaml` 普通备份副本保持用户可写，
避免 librime 将只读 Nix Store 源的权限复制过去后，下次升级无法覆盖备份。
此步骤不修改源符号链接、用户词库或同步文本词库；残留临时词库只能在备份后人工归档，不能自动删除。

在图形会话终端运行：

```bash
fcitx5-diagnose > "$HOME/fcitx5-diagnose.log" 2>&1
fcitx5-remote --check
fcitx5-remote -n
fcitx5-remote -m rime
busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 DebugInfo
QT_QPA_PLATFORM=xcb QT_IM_MODULE=fcitx fcitx5-qt5-immodule-probing
xprop -root XIM_SERVERS _NET_ACTIVE_WINDOW
```

日志包含进程、路径和系统信息，公开前须脱敏。诊断脚本的 `/usr/lib` 搜索不能完整识别
Nix Store 中的模块，且不会自动测试所有插件；不能把“找不到 Qt4/Qt5/Qt6 模块”
直接当作缺包，也不能把已退出的 `fcitx5-remote` 进程当作多个输入法守护进程。
应结合 probing 结果、实际进程的插件映射和 D-Bus 运行状态判断。
GTK3/4 当前有意优先使用原生 Wayland 输入协议，不因脚本提示而全局改成 XIM。

WPS 正文间歇性只能输入英文的问题尚未解决：复现时出现焦点反复切出、
无 `ProcessKeyEvent`，且 X11 激活窗口为 `0x0`，与
[Umbriel 上游 #1155](https://github.com/noctalia-dev/umbriel/issues/1155) 相符。
必须在 **WPS 正文仍保持焦点时** 检查激活状态；切回原生 Wayland 终端后读到
`0x0` 本身不能证明故障。清除 Wayland 环境变量的试验未通过，未保留该改动。
不要以重启输入法、一次输入成功或配置解析通过代替反复切窗后的实际输入验收。

## 构建与测试告警的处理边界

只修复本配置仓库的接线、包组合与测试环境，不修改业务项目或上游项目源码。
TLP 的安装目标限定为自身及已启用的 RDW 手册，PD 手册由 `tlp-pd` 提供；
`package-documentation` check 使用禁止路径冲突的隔离环境验证手册归属及完整性。
代理 VM 的配置使用 nixpkgs 原生 `rebuildImage` 接入模块证书并强制验签，
提供监管数据库，并为非特权构建显式选择 virtiofsd 的 O_PATH 后端；
这些设置仅作用于测试 VM，不切换宿主内核，也不关闭共享目录或验签功能。

Fcitx-Rime 使用 CMake 原生的 `CMAKE_POLICY_VERSION_MINIMUM=3.10`，只传入实际使用的构建与安装参数，避免 ECM 通用 hook 注入无关 KDE 目录；不修改源码或关闭警告。

Gawk 的 Info 目录信息，以及 Fish、Distrobox 和 Okular 手册缺失的 NAME 索引信息，
由相应应用旁的文档 companion 包补齐。原程序和完整手册保留不变；Info 的字节偏移表随新增元数据更新。
`lib/documentation.nix` 只生成文档，不替换程序。上游补齐元数据时修复脚本会拒绝重复添加，提示移除该临时接线。
`documentation-indexes` check 使用真实 `lexgrog` 和 GNU Info 验证合并环境的索引、节点跳转与程序路径；单元测试验证内容保留、字节偏移和上游修复检测。

复核时查看 Fcitx-Rime 的实际构建日志，以及
`nix build .#nixosConfigurations.omen.config.system.build.toplevel --no-link --print-build-logs` 的原始输出，不能以缓存命中代替告警复核。
Umbriel/WPS 的已知焦点问题按维护者要求等待上游，不作本地改动。

## 显示器与系统恢复

内屏默认启用；Kanshi 随 Wayland 会话自动切换已知的 HDMI / 内屏拓扑。外接屏保留原有布局，Noctalia 为未匹配的在线屏幕提供默认登录框。未知拓扑不强制应用关闭输出的策略。

实机验收：仅内屏冷启动登录、连接 HDMI 登录、拔插 HDMI、锁屏时拔插并解锁。Kanshi 未启动时检查内屏默认输出；若它在运行时停止，已应用的输出状态可能保留。

图形会话内可使用 `umbriel msg output-enable eDP-1` 恢复内屏。黑屏时优先使用 Ctrl+Alt+F3 进入 TTY，保存工作后重新登录。系统更新异常时从引导菜单选择已知正常的代际；无法启动时使用 Live USB。无需维护独立救援系统。外部应用资源失效时只临时调整相应模块，不删除用户数据。

### 本机稳定性验收与回滚

确认新代际的冷启动、锁屏热插拔、合盖休眠及唤醒、Wi-Fi/蓝牙/音频恢复和 NVIDIA CUDA 正常后，再认定为已知正常版本。核对 `systemctl --failed`、`systemctl --user --failed` 和 `journalctl --user -b -u home-manager.service`；如有 HM 备份冲突，先人工归档旧备份，不自动覆盖。

在本机已正常启动且当前激活配置也已验收时，可手动保护该启动闭包（不执行切换，不覆盖既有保护链接）：

```bash
readlink -f /run/booted-system
readlink -f /run/current-system
sudo ln -s "$(readlink -f /run/booted-system)" /nix/var/nix/gcroots/known-good-system
sudo nix-store --gc --print-roots
```

仅在两个路径一致且实机验收通过时执行创建链接的命令。该 GC root 保护 Store 闭包，不保证代际继续出现在 Limine 菜单；更换保护目标需人工确认，保留 Live USB。部署前用 `df -h /boot /nix`、`sudo btrfs filesystem usage /`、`sudo snapper -c root list` 和 `sudo snapper -c home list` 检查容量与快照；未取得实际空间数据前不调整 GC 阈值。

SMART 告警使用原生 systembus-notify 转发到 Noctalia。登录后检查 `systemctl --user status systembus-notify.service`，可通过 `dbus-send --system / net.nuetzlich.SystemNotifications.Notify 'string:SMART notification test'` 验证显示路径（并非真实硬盘告警）。任意本地用户可发送此类通知，只用于信任本地用户的个人机器；仍应检查 `journalctl -u smartd`。

Snapper 和系统代际不替代独立磁盘备份。备份目标、加密和恢复测试由用户确认后执行，不自动选择磁盘或上传数据。长时间计算可按需使用 `systemd-inhibit --what=sleep:idle --mode=block -- ./program`，不全局关闭休眠；合盖时仍需检查设备实际策略及散热。
