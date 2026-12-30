{
  inputs,
  pkgs,
  system,
  userConfig,
  hostConfig,
  treefmt,
}:
let
  inherit (pkgs) lib;
  migrationHome = "/srv/users/migration-check";
  migrationUser = userConfig // {
    user = userConfig.user // {
      userName = "migration-check";
      homeDirectory = migrationHome;
    };
  };
  migrationHostConfig = import ../hosts/omen/host.nix { userConfig = migrationUser; };
  hostConfiguration = inputs.self.nixosConfigurations.${hostConfig.hostName}.config;
  homeManagerUserConfiguration = hostConfiguration.home-manager.users.${userConfig.user.userName};
  standardXdgPaths =
    hm:
    let
      home = hm.home.homeDirectory;
    in
    hm.xdg.configHome == "${home}/.config"
    && hm.xdg.dataHome == "${home}/.local/share"
    && hm.xdg.cacheHome == "${home}/.cache"
    && hm.xdg.stateHome == "${home}/.local/state";
  rimeAddons = builtins.filter (
    addon: (addon.pname or "") == "fcitx5-rime"
  ) hostConfiguration.i18n.inputMethod.fcitx5.addons;
  # 验收实际安装的 Fcitx-Rime 数据，不能另拼一个优先级不同的测试数据目录。
  rimeSharedData =
    assert builtins.length rimeAddons == 1;
    builtins.head rimeAddons;
  baseProfileConfiguration = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    specialArgs = {
      inherit inputs;
      userConfig = migrationUser;
      # 基础系统只接收通用路径，不提供 OMEN 的代理端点或硬件参数。
      hostConfig = {
        inherit system;
        inherit (migrationHostConfig) paths;
        hostName = "check-base";
        hostId = "00000001";
        nixosStateVersion = hostConfiguration.system.stateVersion;
      };
    };
    modules = [
      ../system/base.nix
      {
        users.users.${migrationUser.user.userName}.home = migrationHome;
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
  inherit treefmt;
  documentation-indexes =
    let
      manuals = pkgs.buildEnv {
        name = "man-paths";
        paths = homeManagerUserConfiguration.home.packages;
        pathsToLink = [ "/share/man" ];
        extraOutputsToInstall = [ "man" ];
        ignoreCollisions = true;
      };
    in
    pkgs.runCommand "documentation-index-check"
      {
        nativeBuildInputs = [
          pkgs.python3
          pkgs.man-db
          pkgs.texinfoInteractive
        ];
      }
      ''
        python ${../scripts}/test-documentation-index.py
        for page in fish-doc fish-faq fish-for-bash-users fish-completions \
          fish-prompt-tutorial fish-terminal-compatibility fish-interactive \
          fish-tutorial fish-language distrobox-compatibility; do
          gzip -dc "${manuals}/share/man/man1/$page.1.gz" > "$page.1"
          lexgrog "$page.1"
        done
        gzip -dc ${manuals}/share/man/tr/man1/okular.1.gz > okular.1
        lexgrog okular.1
        info --file=${hostConfiguration.system.path}/share/info/gawknotes.info \
          --node='General Maintainership' --output=info-node.txt
        grep -Fq 'General Maintainership' info-node.txt
        grep -Fq '(gawknotes)' ${hostConfiguration.system.path}/share/info/dir
        test "$(readlink -f ${homeManagerUserConfiguration.home.path}/bin/fish)" \
          = "$(readlink -f ${pkgs.fish}/bin/fish)"
        touch "$out"
      '';
  package-documentation =
    let
      tlp = hostConfiguration.services.tlp.package;
      tlpPd = hostConfiguration.services.tlp.pd.package;
      manualEnvironment = pkgs.buildEnv {
        name = "tlp-manual-ownership";
        paths = [
          tlp
          tlpPd
        ];
        pathsToLink = [ "/share/man" ];
        ignoreCollisions = false;
      };
    in
    pkgs.runCommand "package-documentation-check" { } ''
      test -x ${tlp}/bin/tlp
      test -x ${tlpPd}/bin/tlpctl
      test -s ${tlp}/share/man/man8/tlp.8.gz
      test -s ${tlp}/share/man/man8/tlp-rdw.8.gz
      for page in man1/tlpctl.1.gz man8/tlp-pd.8.gz man8/tlp-pd.service.8.gz; do
        test ! -e "${tlp}/share/man/$page"
        test -s "${tlpPd}/share/man/$page"
        test -s "${manualEnvironment}/share/man/$page"
      done
      touch "$out"
    '';
  zed-terminal =
    pkgs.runCommand "zed-terminal-check"
      {
        nativeBuildInputs = [
          pkgs.python3
          pkgs.starship
        ];
      }
      ''
        python ${../scripts/check-zed-terminal.py} \
          ${pkgs.writeText "zed-user-settings.json" (builtins.toJSON homeManagerUserConfiguration.programs.zed-editor.userSettings)} \
            ${pkgs.runtimeShell}
          touch "$out"
      '';
  pre-commit = inputs.git-hooks.lib.${system}.run {
    src = inputs.self;
    excludes = [ ".*hardware-configuration\\.nix$" ];
    hooks = {
      deadnix.enable = true;
      statix = {
        enable = true;
        settings.ignore = [ "hardware-configuration.nix" ];
      };
    };
  };

  path-consistency =
    assert homeManagerUserConfiguration.home.homeDirectory == userConfig.user.homeDirectory;
    assert standardXdgPaths homeManagerUserConfiguration;
    assert standardXdgPaths
      baseProfileConfiguration.config.home-manager.users.${migrationUser.user.userName};
    assert hostConfiguration.programs.nh.flake == hostConfig.paths.configurationRepository;
    assert hostConfiguration.sops.age.keyFile == hostConfig.paths.sopsAgeKeyFile;
    assert
      hostConfiguration.sops.templates.nix-access-tokens.path == hostConfig.paths.nixAccessTokensFile;
    assert
      hostConfiguration.services.mihomo.extraOpts == "-ext-ctl ${hostConfig.proxy.controllerEndpoint}";
    assert
      homeManagerUserConfiguration.xdg.desktopEntries.metacubexd.exec
      == "xdg-open ${hostConfig.proxy.dashboardUrl}";
    assert
      homeManagerUserConfiguration.programs.umbriel.settings.keybinds."Mod+Shift+P"
      == "spawn xdg-open ${hostConfig.proxy.dashboardUrl}";
    # 演练非 /home 的目标家目录；不得从当前宿主机读取路径。
    assert migrationHostConfig.paths.configurationRepository == "${migrationHome}/nixos-config";
    assert migrationHostConfig.paths.sopsAgeKeyFile == hostConfig.paths.sopsAgeKeyFile;
    pkgs.runCommand "path-consistency-check" { } ''touch "$out"'';
  # 发行版必须匹配；stateVersion 记录初始化历史，不参与版本对齐。
  release-alignment =
    assert homeManagerUserConfiguration.home.version.release == hostConfiguration.system.nixos.release;
    assert homeManagerUserConfiguration.home.enableNixpkgsReleaseCheck;
    assert homeManagerUserConfiguration.programs.nixvim.version.enableNixpkgsReleaseCheck;
    assert
      homeManagerUserConfiguration.programs.nixvim.version.release
      == hostConfiguration.system.nixos.release;
    assert inputs.home-manager.inputs.nixpkgs.outPath == inputs.nixpkgs.outPath;
    assert inputs.nixvim.inputs.nixpkgs.outPath == inputs.nixpkgs.outPath;
    assert inputs.nixvim.inputs.flake-parts.outPath == inputs.flake-parts.outPath;
    assert inputs.selector4nix.inputs.flake-parts.outPath == inputs.flake-parts.outPath;
    assert inputs.omen-rs.inputs.naersk.inputs.nixpkgs.outPath == inputs.nixpkgs.outPath;
    pkgs.runCommand "release-alignment-check" { } ''touch "$out"'';
  xdg-user-dirs = pkgs.runCommand "xdg-user-dirs-check" { } ''
    mkdir -p config
    cp ${homeManagerUserConfiguration.xdg.configFile."user-dirs.dirs".source} config/user-dirs.dirs
    export XDG_CONFIG_HOME="$PWD/config"
    test "$(${pkgs.xdg-user-dirs}/bin/xdg-user-dir DOWNLOAD)" = ${lib.escapeShellArg homeManagerUserConfiguration.xdg.userDirs.download}
    test "$(${pkgs.xdg-user-dirs}/bin/xdg-user-dir DOCUMENTS)" = ${lib.escapeShellArg homeManagerUserConfiguration.xdg.userDirs.documents}
    touch "$out"
  '';
  # 使用 Fcitx 自身解析器，防止无效键名被静默变成空快捷键。
  fcitx5-config =
    let
      fcitxPackage = hostConfiguration.i18n.inputMethod.package;
    in
    assert hostConfiguration.i18n.inputMethod.enable;
    assert hostConfiguration.i18n.inputMethod.type == "fcitx5";
    assert !hostConfiguration.i18n.inputMethod.fcitx5.ignoreUserConfig;
    assert builtins.elem pkgs.xprop hostConfiguration.environment.systemPackages;
    pkgs.runCommandCC "fcitx5-config-check"
      {
        nativeBuildInputs = [ pkgs.pkg-config ];
        buildInputs = [ pkgs.fcitx5 ];
      }
      ''
        $CXX -std=c++20 -Wall -Wextra -Werror ${../scripts/check-fcitx5-config.cpp} \
          $(pkg-config --cflags --libs Fcitx5Core) -o check-fcitx5
        cp ${homeManagerUserConfiguration.xdg.configFile."fcitx5/config".source} config
        chmod u+w config
        ./check-fcitx5 config
        sed 's/Control+space/Ctrl+space/' config > invalid-key
        if ./check-fcitx5 invalid-key > invalid-key.log 2>&1; then
          echo "Invalid Ctrl spelling was accepted" >&2
          exit 1
        fi
        grep -q 'Hotkey/TriggerKeys/0' invalid-key.log
        cp config unknown-option
        printf '\n[Behavior]\nUnknownFcitxOption=True\n' >> unknown-option
        if ./check-fcitx5 unknown-option > unknown-option.log 2>&1; then
          echo "Unknown Fcitx option was accepted" >&2
          exit 1
        fi
        grep -q 'Unknown Fcitx option: Behavior/UnknownFcitxOption' unknown-option.log
        cp config conflicting-group
        printf '\n[Hotkey/EnumerateGroupForwardKeys]\n0=Control+space\n' >> conflicting-group
        if ./check-fcitx5 conflicting-group > conflicting-group.log 2>&1; then
          echo "Conflicting group shortcut was accepted" >&2
          exit 1
        fi
        grep -q 'must not bind group-switch keys' conflicting-group.log
        for addon in rime fcitx4frontend ibusfrontend xim xcb waylandim; do
          test -f "${fcitxPackage}/share/fcitx5/addon/$addon.conf"
        done
        test -f ${fcitxPackage}/${pkgs.libsForQt5.qtbase.qtPluginPrefix}/platforminputcontexts/libfcitx5platforminputcontextplugin.so
        test -f ${fcitxPackage}/${pkgs.qt6.qtbase.qtPluginPrefix}/platforminputcontexts/libfcitx5platforminputcontextplugin.so
        test -x ${fcitxPackage}/bin/fcitx5-qt5-immodule-probing
        test -x ${fcitxPackage}/bin/fcitx5-qt6-immodule-probing
        cmp ${fcitxPackage}/share/rime-data/double_pinyin_flypy.schema.yaml ${pkgs.rime-ice}/share/rime-data/double_pinyin_flypy.schema.yaml
        cmp ${rimeSharedData}/share/rime-data/double_pinyin_flypy.schema.yaml ${pkgs.rime-ice}/share/rime-data/double_pinyin_flypy.schema.yaml
        grep -q '^Exec=${fcitxPackage}/bin/fcitx5' ${fcitxPackage}/etc/xdg/autostart/org.fcitx.Fcitx5.desktop
        grep -q '^Exec=${fcitxPackage}/bin/fcitx5' ${fcitxPackage}/share/dbus-1/services/org.fcitx.Fcitx5.service
        mkdir -p sync-test/device
        printf 'snapshot\n' > sync-test/device/default.custom.yaml
        printf 'dictionary\n' > sync-test/device/rime_ice.userdb.txt
        printf 'immutable source\n' > source.yaml
        chmod 444 sync-test/device/default.custom.yaml sync-test/device/rime_ice.userdb.txt source.yaml
        ln -s "$PWD/source.yaml" sync-test/device/linked.yaml
        bash ${../scripts/prepare-rime-sync.sh} "$PWD/sync-test"
        test -w sync-test/device/default.custom.yaml
        test ! -w sync-test/device/rime_ice.userdb.txt
        test ! -w source.yaml
        test -L sync-test/device/linked.yaml
        bash ${../scripts/prepare-rime-sync.sh} "$PWD/sync-test"
        bash ${../scripts/prepare-rime-sync.sh} "$PWD/not-created"
        test ! -e not-created
        echo "Fcitx frontends, Qt plugins and addon-aware startup entries verified"
        touch "$out"
      '';
  # 实际部署到隔离目录，避免只构建 HM 却漏检无效方案补丁和词库。
  rime-config =
    pkgs.runCommandCC "rime-config-check"
      {
        nativeBuildInputs = [
          pkgs.librime
          pkgs.pkg-config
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
                  let
                    relative = lib.removePrefix "fcitx5/rime/" name;
                  in
                  ''
                    mkdir -p ${lib.escapeShellArg "user/${builtins.dirOf relative}"}
                    ln -s ${lib.escapeShellArg "${file.source}"} ${lib.escapeShellArg "user/${relative}"}
                  ''
                )
                (
                  lib.filterAttrs (
                    name: _: lib.hasPrefix "fcitx5/rime/" name
                  ) homeManagerUserConfiguration.xdg.dataFile
                )
            )}
             rime_deployer --build "$PWD/user" ${rimeSharedData}/share/rime-data "$PWD/user/build" > deploy.log 2>&1 || { cat deploy.log; exit 1; }
              python ${../scripts/check-rime.py} "$PWD/user" ${rimeSharedData}/share/rime-data
              $CC -Wall -Wextra -Werror ${../scripts/check-rime-runtime.c} \
                $(pkg-config --cflags --libs rime) -o rime-runtime
              ./rime-runtime ${rimeSharedData}/share/rime-data "$PWD/user" > runtime.log 2>&1 || { cat runtime.log; exit 1; }
              cat runtime.log
              if grep -Ei 'warning|error' runtime.log; then
                echo "Rime runtime warnings or errors block acceptance" >&2
                exit 1
              fi
            touch "$out"
      '';
  # 使用所装合成器校验主配置和主机 include；不读取宿主机 ~/.config。
  umbriel-config =
    assert homeManagerUserConfiguration.programs.noctalia.systemd.enable;
    assert
      !(builtins.elem "noctalia" homeManagerUserConfiguration.programs.umbriel.settings.general.autostart);
    assert
      !(builtins.elem "fcitx5" homeManagerUserConfiguration.programs.umbriel.settings.general.autostart);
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
    assert homeManagerUserConfiguration.services.kanshi.enable;
    assert lib.all (
      entry: lib.any (output: output.status == "enable") entry.profile.outputs
    ) homeManagerUserConfiguration.services.kanshi.settings;
    pkgs.runCommand "umbriel-config-check" { nativeBuildInputs = [ pkgs.python3 ]; } ''
      mkdir config
      cp ${homeManagerUserConfiguration.xdg.configFile."umbriel/config.toml".source} config/config.toml
      cp ${homeManagerUserConfiguration.xdg.configFile."umbriel/machine.toml".source} config/machine.toml
      # 外屏缺失或 Kanshi 未启动时，内屏必须默认可用。
      python - <<'PY'
      import tomllib

      with open("config/machine.toml", "rb") as stream:
          config = tomllib.load(stream)
      assert config["output"]["eDP-1"].get("enabled", True) is True
      PY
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
  nix-cache =
    let
      selector = hostConfiguration.services.selector4nix;
      keys = hostConfiguration.nix.settings.trusted-public-keys;
      sources = selector.settings.substituters;
      mirrors = lib.filter (s: s.url != "https://cache.nixos.org/") sources;
    in
    assert selector.enable && selector.enablePersistentCaching;
    assert selector.configureSubstituter == "overwrite";
    assert selector.settings.proxy.resolution_policy == "preference";
    assert lib.any (s: s.url == "https://cache.nixos.org/" && s.priority == 15) sources;
    assert mirrors != [ ] && lib.all (s: s.priority == 10 && lib.hasPrefix "https://" s.url) mirrors;
    assert lib.allUnique (map (s: s.url) sources);
    assert hostConfiguration.nix.settings.substituters == [ "http://127.0.0.1:5496/" ];
    assert
      hostConfiguration.nix.settings.extra-substituters == [
        "https://noctalia.cachix.org/"
        "https://catppuccin.cachix.org/"
      ];
    assert lib.all (name: lib.any (lib.hasPrefix "${name}:") keys) [
      "cache.nixos.org-1"
      "noctalia.cachix.org-1"
      "catppuccin.cachix.org-1"
    ];
    pkgs.runCommand "nix-cache-check" { } ''touch "$out"'';

  headless-proxy =
    let
      proxy =
        (baseProfileConfiguration.extendModules {
          specialArgs.hostConfig = migrationHostConfig // {
            hostName = "check-proxy";
            hostId = "00000002";
          };
          modules = [
            ../hosts/omen/proxy.nix
            { networking.networkmanager.enable = false; }
          ];
        }).config;
      name = migrationUser.user.userName;
      user = proxy.home-manager.users.${name};
    in
    assert proxy.services.mihomo.enable && proxy.services.sub-store.enable;
    assert builtins.elem pkgs.mihomo-tui user.home.packages;
    assert !(user.xdg.desktopEntries ? metacubexd);
    assert !(proxy.programs.umbriel.enable or false);
    assert !(builtins.elem "networkmanager" proxy.users.users.${name}.extraGroups);
    builtins.deepSeq proxy.system.build.toplevel.drvPath (
      pkgs.runCommand "headless-proxy-check" { } ''touch "$out"''
    );

  headless-development =
    let
      dev =
        (baseProfileConfiguration.extendModules {
          modules = [ ../system/development.nix ];
        }).config;
      user = dev.home-manager.users.${migrationUser.user.userName};
    in
    assert user.programs.git.enable && user.programs.nixvim.enable;
    assert user.programs.nixvim.plugins.lsp.servers.nixd.enable;
    assert !user.programs.vscode.enable && !user.programs.zed-editor.enable;
    assert !(dev.programs.umbriel.enable or false);
    assert !dev.virtualisation.podman.enable;
    builtins.deepSeq dev.system.build.toplevel.drvPath (
      pkgs.runCommand "headless-development-check" { } ''touch "$out"''
    );
  # 验证基础组合可独立求值，不隐含桌面、Btrfs 或主机私有网络。
  base-profile =
    assert baseProfileConfiguration.config.services.snapper.configs == { };
    assert !baseProfileConfiguration.config.programs.nix-ld.enable;
    assert !baseProfileConfiguration.config.programs.appimage.enable;
    assert !baseProfileConfiguration.config.virtualisation.podman.enable;
    assert !baseProfileConfiguration.config.i18n.inputMethod.enable;
    assert !baseProfileConfiguration.config.boot.loader.limine.enable;
    assert !baseProfileConfiguration.config.services.mihomo.enable;
    assert !(baseProfileConfiguration.config.services.sub-store.enable or false);
    assert !(baseProfileConfiguration.config.services.selector4nix.enable or false);
    assert lib.any (lib.hasPrefix "https://cache.nixos.org")
      baseProfileConfiguration.config.nix.settings.substituters;
    assert !(baseProfileConfiguration.config.programs.umbriel.enable or false);
    builtins.deepSeq baseProfileConfiguration.config.system.build.toplevel.drvPath (
      pkgs.runCommand "base-profile-check" { } ''touch "$out"''
    );
}
// import ./proxy-checks.nix {
  inherit
    pkgs
    lib
    hostConfiguration
    homeManagerUserConfiguration
    ;
}
