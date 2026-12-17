{
  description = "NixOS 配置";

  inputs = {
    # 27.05pre：主包集和 Home Manager 同步跟踪开发分支。
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Keep Nyx's package set for its binary cache; reuse our HM module source.
    chaotic = {
      url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };
    # Nixvim 和 selector4nix 共享此依赖。仓库本身使用原生 outputs。
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      # 主线与系统 27.05pre 对齐，共享主包集。
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # 使用上游构建以复用 Noctalia 二进制缓存。
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    # Prefer the upstream Cachix-built Luciole package.
    luciole.url = "github:noctalia-dev/luciole/cachix";
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    umbriel = {
      url = "github:noctalia-dev/umbriel";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    selector4nix = {
      url = "github:StarryReverie/selector4nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
    omen-rs = {
      url = "github:RanEigen/omen-rs/1ca90bb474dc6b35edc33932c0cb9f3b41cab1be";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.naersk.inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      userConfig = import ./settings.nix;
      hostConfig = import ./hosts/omen/host.nix { inherit userConfig; };
      inherit (hostConfig) system;
      pkgs = import nixpkgs {
        inherit system;
        config = userConfig.nix.nixpkgsConfig;
      };
      formatting = inputs.treefmt-nix.lib.evalModule pkgs {
        projectRootFile = "flake.nix";
        programs = {
          nixfmt.enable = true;
          shfmt.enable = true;
          taplo.enable = true;
        };
        settings.excludes = [ "**/hardware-configuration.nix" ];
      };
    in
    {
      nixosConfigurations.${hostConfig.hostName} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs userConfig hostConfig; };
        modules = [ ./hosts/omen ];
      };

      devShells.${system} = import ./flake/devshell.nix { inherit pkgs; };
      formatter.${system} = formatting.config.build.wrapper;
      checks.${system} = import ./flake/checks.nix {
        inherit
          inputs
          pkgs
          system
          userConfig
          hostConfig
          ;
        treefmt = formatting.config.build.check inputs.self;
      };
    };
}
