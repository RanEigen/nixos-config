# Temporary Nixpkgs build fixes. Remove each override when its upstream fix is
# included by the locked nixpkgs input.
final: prev: {
  # Upstream PR #584716: add the native/system dependencies expected by the
  # crate's oniguruma and AWS-LC probes.
  mcat-unwrapped = prev.mcat-unwrapped.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [
      final.aws-lc
      final.oniguruma
    ];
  });

  # Upstream PR #585019.
  topgrade = prev.topgrade.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.aws-lc ];
  });

  # Upstream PR #586284.
  npc = prev.npc.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.aws-lc ];
  });

  # flake-checker also needs these native/system dependencies for its Rust
  # build. No package version or runtime behavior is changed.
  flake-checker = prev.flake-checker.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ final.zstd ];
  });

  # aws-lc-sys 0.46 cannot discover Nixpkgs' AWS-LC in clash-verge-rev's
  # build. Disable system-library mode for its nested Rust derivation and let
  # the crate vendor AWS-LC. The wrapper embeds that derivation's store path.
  clash-verge-rev =
    let
      old = prev.clash-verge-rev;
      unwrapped = old.unwrapped.overrideAttrs (_: {
        dontCargoUseSystemLibs = true;
        # The per-crate aws-lc-sys override injects `=1` via Cargo config;
        # override it in the build environment so aws-lc-sys uses its vendor.
        env.AWS_LC_SYS_USE_SYSTEM = "0";
      });
    in
    old.overrideAttrs (attrs: {
      installPhase =
        let
          phase =
            builtins.replaceStrings
              [ (builtins.unsafeDiscardStringContext (toString old.unwrapped)) ]
              [ (builtins.unsafeDiscardStringContext (toString unwrapped)) ]
              (builtins.unsafeDiscardStringContext attrs.installPhase);
          context = builtins.removeAttrs (builtins.getContext attrs.installPhase) [
            (builtins.unsafeDiscardStringContext old.unwrapped.drvPath)
          ];
        in
        builtins.appendContext phase (context // builtins.getContext (toString unwrapped));
      passthru = (attrs.passthru or { }) // {
        inherit unwrapped;
      };
    });
}
