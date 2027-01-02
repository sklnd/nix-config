{
  description = "Configuration for multiple computers using flakes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";
    nixos-apple-silicon.url = "github:nix-community/nixos-apple-silicon";
    # shortcut: pin tmux until a newer release fixes the split-pane redraw regression.
    nixpkgs-tmux.url = "github:NixOS/nixpkgs/3d5072d4576db81df6e1c7fc23eadec306677491";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nvim = {
      url = "github:sklnd/nvim";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    pi-agent = {
      url = "github:sklnd/pi-agent";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.llm-agents.follows = "llm-agents";
    };
    rex.url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    rex-rune.url = "github:shuv1337/rex-rune/v0.23.1";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    nixos-apple-silicon,
    nixpkgs-tmux,
    home-manager,
    nix-darwin,
    nvim,
    llm-agents,
    pi-agent,
    rex,
    rex-rune,
    sops-nix,
    ...
  }: let
    # Custom packages overlay
    customPackages = final: _rev: {
      snd-ctl = final.callPackage ./pkgs/snd-ctl.nix {};
    };

    # Automatically generate host configurations
    hostConfigurations = builtins.listToAttrs (
      map (machine: {
        name = machine;
        value = let
          system = import ./machines/${machine}/system.nix {};
        in {
          inherit (system) hostPlatform;
          configuration = ./machines/${machine}/configuration.nix;
          home = ./machines/${machine}/home.nix;
        };
      }) (builtins.attrNames (builtins.readDir ./machines))
    );

    # Use the NixOS revision tested by the Asahi maintainers, only on grouse.
    grouseHost =
      hostConfigurations.grouse
      // {
        nixpkgs = nixos-apple-silicon.inputs.nixpkgs;
        extraModules = [nixos-apple-silicon.nixosModules.default];
      };

    # Helper to build nixos or darwin configurations
    buildNixosSystemConfig = host:
      (host.nixpkgs or nixpkgs).lib.nixosSystem {
        system = host.hostPlatform;
        specialArgs = {inherit nvim host;};
        modules =
          [
            host.configuration
            ./modules/system-common.nix
            ./modules/nvim.nix
            ./modules/system/secrets.nix
            sops-nix.nixosModules.sops
            {nixpkgs.overlays = [customPackages];}
          ]
          ++ (host.extraModules or []);
      };
    buildDarwinSystemConfig = {
      host,
      extraModules ? [],
    }:
      nix-darwin.lib.darwinSystem {
        system = host.hostPlatform;
        specialArgs = {inherit nvim host;};
        modules =
          [
            host.configuration
            ./modules/system-common.nix
            ./modules/nvim.nix
            {nixpkgs.overlays = [customPackages];}
          ]
          ++ extraModules;
      };

    buildHomeConfig = {
      host,
      gui,
      extraModules ? [],
    }:
      home-manager.lib.homeManagerConfiguration {
        pkgs = (host.nixpkgs or nixpkgs).legacyPackages.${host.hostPlatform};
        extraSpecialArgs = {inherit nvim host llm-agents pi-agent nixpkgs-tmux;};
        modules =
          [
            host.home
            ./modules/home/home.nix
            ./modules/home/git.nix
            ./modules/home/tmux.nix
            ./modules/home/zsh.nix
            (
              if gui
              then ./modules/home/gui.nix
              else {}
            )
          ]
          ++ extraModules;
      };
  in {
    nixosConfigurations = {
      hydrogen = buildNixosSystemConfig hostConfigurations.hydrogen;
      helium = buildNixosSystemConfig hostConfigurations.helium;
      grouse = buildNixosSystemConfig grouseHost;
      lithium = buildNixosSystemConfig hostConfigurations.lithium;
    };

    darwinConfigurations = {
      quail = buildDarwinSystemConfig {host = hostConfigurations.quail;};
    };

    homeConfigurations = {
      "chris@hydrogen" = buildHomeConfig {
        host = hostConfigurations.hydrogen;
        gui = false;
        extraModules = [rex.homeManagerModules.default];
      };
      "chris@helium" = buildHomeConfig {
        host = hostConfigurations.helium;
        gui = false;
        extraModules = [rex.homeManagerModules.default];
      };
      "chris@lithium" = buildHomeConfig {
        host = hostConfigurations.lithium;
        gui = false;
        extraModules = [rex.homeManagerModules.default];
      };
      "chris@grouse" = buildHomeConfig {
        host = grouseHost;
        gui = true;
        extraModules = [
          rex.homeManagerModules.default
          {home.packages = [rex-rune.packages.${grouseHost.hostPlatform}.rex-rune];}
        ];
      };
      "chris@quail" = buildHomeConfig {
        host = hostConfigurations.quail;
        gui = true;
      };
    };

    lib = {
      inherit buildDarwinSystemConfig buildHomeConfig;
    };

    packages = nixpkgs.lib.genAttrs ["aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux"] (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in
      {
        mise =
          if pkgs.stdenv.hostPlatform.isDarwin
          then pkgs.callPackage ./pkgs/vendored/mise.nix {}
          else pkgs.mise;
      }
      // nixpkgs.lib.optionalAttrs (builtins.elem system ["aarch64-darwin" "x86_64-darwin"]) {
        snd-ctl = nixpkgs.legacyPackages.${system}.callPackage ./pkgs/snd-ctl.nix {};
        rex-terminal = nixpkgs.legacyPackages.${system}.callPackage ./pkgs/vendored/rex-terminal.nix {};
      });
  };
}
