{ inputs, ... }:
{
  imports = [
    inputs.treefmt-nix.flakeModule
    inputs.git-hooks.flakeModule
  ];
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    let
      userConfig = import ../config;
      hostConfig = import ../hosts/omen/host.nix { inherit userConfig; };
      hostConfiguration = inputs.self.nixosConfigurations.${hostConfig.hostName}.config;
      homeManagerUserConfiguration = hostConfiguration.home-manager.users.${userConfig.user.userName};
      rimeSharedData = pkgs.symlinkJoin {
        name = "rime-check-shared-data";
        paths = [
          pkgs.rime-ice
          pkgs.rime-data
        ];
      };
      baseProfileConfiguration = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit inputs;
          inherit userConfig;
          hostConfig = hostConfig // {
            hostName = "check-base";
            hostId = "00000001";
            nixosStateVersion = hostConfiguration.system.stateVersion;
          };
        };
        modules = [
          inputs.selector4nix.nixosModules.selector4nix
          ../profiles/base.nix
          {
            boot.loader.grub.enable = false;
            fileSystems."/" = {
              device = "none";
              fsType = "tmpfs";
            };
          }
        ];
      };
    in
    {
      treefmt = {
        projectRootFile = "flake.nix";
        programs = {
          nixfmt.enable = true;
          shfmt.enable = true;
          taplo.enable = true;
        };
        settings.excludes = [ "**/hardware-configuration.nix" ];
      };
      pre-commit.settings = {
        excludes = [ ".*hardware-configuration\\.nix$" ];
        hooks = {
          deadnix.enable = true;
          statix = {
            enable = true;
            settings.ignore = [ "hardware-configuration.nix" ];
          };
        };
      };
      checks = {
        xdg-user-dirs = pkgs.runCommand "xdg-user-dirs-check" { } ''
          mkdir -p config
          cp ${homeManagerUserConfiguration.xdg.configFile."user-dirs.dirs".source} config/user-dirs.dirs
          export XDG_CONFIG_HOME="$PWD/config"
          test "$(${pkgs.xdg-user-dirs}/bin/xdg-user-dir DOWNLOAD)" = ${lib.escapeShellArg homeManagerUserConfiguration.xdg.userDirs.download}
          test "$(${pkgs.xdg-user-dirs}/bin/xdg-user-dir DOCUMENTS)" = ${lib.escapeShellArg homeManagerUserConfiguration.xdg.userDirs.documents}
          touch "$out"
        '';
        # 实际部署到隔离目录，避免只构建 HM 却漏检无效方案补丁和词库。
        rime-config =
          pkgs.runCommand "rime-config-check"
            {
              nativeBuildInputs = [
                pkgs.librime
                (pkgs.python3.withPackages (p: [ p.pyyaml ]))
              ];
            }
            ''
              export HOME="$TMPDIR/home"
              export GLOG_logtostderr=1
                  mkdir -p "$HOME" user/build
                  ${lib.concatStringsSep "\n" (
                    lib.mapAttrsToList
                      (
                        name: file:
                        "ln -s ${lib.escapeShellArg "${file.source}"} user/${lib.escapeShellArg (lib.removePrefix "fcitx5/rime/" name)}"
                      )
                      (
                        lib.filterAttrs (
                          name: _: lib.hasPrefix "fcitx5/rime/" name
                        ) homeManagerUserConfiguration.xdg.dataFile
                      )
                  )}
                   rime_deployer --build "$PWD/user" ${rimeSharedData}/share/rime-data "$PWD/user/build" > deploy.log 2>&1 || { cat deploy.log; exit 1; }
                   python ${../scripts/check-rime.py} "$PWD/user" ${rimeSharedData}/share/rime-data
                  touch "$out"
            '';
        # 检查手写的日常缩写及要求保留的插件，不执行任何展开命令。
        shell-shortcuts =
          pkgs.runCommand "shell-shortcuts-check"
            {
              nativeBuildInputs = [
                pkgs.fish
                pkgs.python3
              ];
            }
            ''
              export HOME="$TMPDIR/home"
              mkdir -p "$HOME"
              python ${../scripts/check-shell.py} ${
                pkgs.writeText "shell-shortcuts.json" (
                  builtins.toJSON {
                    functions = homeManagerUserConfiguration.programs.fish.functions;
                    functionNames = builtins.attrNames homeManagerUserConfiguration.programs.fish.functions;
                    abbrs = homeManagerUserConfiguration.programs.fish.shellAbbrs;
                    aliases = homeManagerUserConfiguration.programs.fish.shellAliases;
                    plugins = map (plugin: plugin.name) homeManagerUserConfiguration.programs.fish.plugins;
                  }
                )
              }
              touch "$out"
            '';
        # 使用所装合成器校验主配置和主机 include；不读取宿主机 ~/.config。
        umbriel-config =
          assert homeManagerUserConfiguration.programs.noctalia.systemd.enable;
          assert
            !(builtins.elem "noctalia" homeManagerUserConfiguration.programs.umbriel.settings.general.autostart);
          assert homeManagerUserConfiguration.services.wlsunset.enable;
          assert homeManagerUserConfiguration.services.wlsunset.duration == null;
          assert
            homeManagerUserConfiguration.services.wlsunset.systemdTarget
            == homeManagerUserConfiguration.wayland.systemd.target;
          assert
            homeManagerUserConfiguration.programs.umbriel.settings.environment.QS_ICON_THEME
            == homeManagerUserConfiguration.gtk.iconTheme.name;
          assert builtins.elem "machine.toml"
            homeManagerUserConfiguration.programs.umbriel.settings.include.optional.files;
          pkgs.runCommand "umbriel-config-check" { } ''
            mkdir config
            cp ${homeManagerUserConfiguration.xdg.configFile."umbriel/config.toml".source} config/config.toml
            cp ${homeManagerUserConfiguration.xdg.configFile."umbriel/machine.toml".source} config/machine.toml
            chmod u+w config/machine.toml
            ${lib.getExe hostConfiguration.programs.umbriel.package} config validate -c "$PWD/config/config.toml"

            # 反向测试：include 中的未知表必须被发现，不能静默漏检主机配置。
            printf '\n[umbriel_check_invalid]\ninvalid = true\n' >> config/machine.toml
            if ${lib.getExe hostConfiguration.programs.umbriel.package} config validate \
              -c "$PWD/config/config.toml" > invalid.log 2>&1; then
              echo "Umbriel validation failed to reject an invalid machine include" >&2
              exit 1
            fi
            grep -Fq 'umbriel_check_invalid' invalid.log
            touch "$out"
          '';
        architecture = pkgs.runCommand "architecture-check" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          python ${../scripts/check-architecture.py} ${inputs.self}
          touch "$out"
        '';
        # Clash Verge 的系统包由 NixOS 模块提供，不重复放入 Home Manager。
        proxy-client =
          assert hostConfiguration.programs.clash-verge.enable;
          assert hostConfiguration.programs.clash-verge.package == pkgs.clash-verge-rev;
          assert !(homeManagerUserConfiguration.home.sessionVariables ? fcproxy_port);
          pkgs.runCommand "proxy-client-check" { } ''touch "$out"'';
        # 验证基础组合可独立求值，不隐含桌面、Btrfs 或主机私有网络。
        base-profile =
          assert baseProfileConfiguration.config.services.snapper.configs == { };
          assert !baseProfileConfiguration.config.i18n.inputMethod.enable;
          assert !baseProfileConfiguration.config.boot.loader.limine.enable;
          assert !(baseProfileConfiguration.config.programs.umbriel.enable or false);
          builtins.deepSeq baseProfileConfiguration.config.system.build.toplevel.drvPath (
            pkgs.runCommand "base-profile-check" { } ''touch "$out"''
          );
      };
    };
}
