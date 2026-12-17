{ inputs, userConfig, ... }:
{
  imports = [
    inputs.chaotic.nixosModules.default
    ../../system/base.nix
    ../../system/desktop.nix
    ../../system/development.nix
    ../../system/containers.nix
    ../../system/nix-ld.nix
    ../../system/nix-cache.nix
    ./proxy.nix

    ./hardware-configuration.nix # 生成的磁盘与硬件事实
    ./hardware.nix # GPU、蓝牙与显卡环境
    ./input.nix # 本机输入设备权限与兼容
    ./boot.nix # 引导、内核与 Windows 启动项
    ./storage.nix # 快照与 scrub
    ./performance.nix # 调度、功耗与资源限额
    ./omen.nix # EC 解锁与风扇策略
  ];
  home-manager.users.${userConfig.user.userName}.imports = [
    ./desktop.nix
    ../../home/desktop/mihomo.nix
    ../../home/editors/vscode.nix
    ../../home/editors/zed.nix
  ];
}
