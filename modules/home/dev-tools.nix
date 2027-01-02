# Configuration and tooling for software development
{
  config,
  lib,
  pkgs,
  llm-agents,
  ...
}: let
  cfg = config.sk.home.devTools;
in {
  options.sk.home.devTools.installCommonPackages = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Install common development tools when they are not supplied by the system.";
  };

  config = {
    home.packages =
      with pkgs;
      with llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
        [
          aws-vault
          delta
          difftastic
          doctl
          jq
          jre
          (mycli.overrideAttrs (old: {
            # shortcut: relax the 3.23.x pin until nixpkgs fixes mycli's dependency constraint.
            pythonRelaxDeps = (old.pythonRelaxDeps or []) ++ ["pycryptodomex"];
          }))
          neovim-remote
          ngrok
          postgresql
          rustup
          stylua
          tig
          tilt
          tokei

          (pkgs.callPackage ../../pkgs/vendored/plannotator.nix {})
        ]
        ++ lib.optionals cfg.installCommonPackages [
          autoconf
          automake
          bison
          cmake
          fd
          gh
          grpcurl
          libtool
          pkg-config
          ripgrep
          shfmt
          yq
          xz
        ]
        ++ lib.optionals (!stdenv.hostPlatform.isDarwin) [
          gcc # Darwin uses Xcode's tools.
        ];

    programs = {
      awscli.enable = true;
      direnv.enable = true;
      mise = {
        enable = true;
        # shortcut: use the vendored release on Darwin until nixpkgs includes the tool verification fix.
        package =
          if pkgs.stdenv.hostPlatform.isDarwin
          then pkgs.callPackage ../../pkgs/vendored/mise.nix {}
          else pkgs.mise;
        globalConfig = {
          settings = {
            experimental = true;
            activate_aggressive = true;
            all_compile = false;
          };
          tools = {
            node = "26";
            uv = "0.14";
            python = "3.15";
            just = "latest";
          };
          settings.pipx.uvx = true;
        };
      };
    };
  };
}
