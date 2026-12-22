{
  lib,
  pkgs,
  ...
}: let
  sshDropIn = "config.d/50-nix.conf";
in {
  imports = [
    ./applications.nix
    ./dev-tools.nix
    ./pi.nix
  ];
  home = {
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
    ];
    stateVersion = "23.11";

    shellAliases = {
      ls = "ls --color";
      cat = "bat";
      top = "btop";
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
  };
  # Leave the main SSH config writable for local tools and settings.
  home.file.".ssh/config".target = ".ssh/${sshDropIn}";
  home.activation.ensureSshInclude = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run ${lib.getExe pkgs.python315} ${../../scripts/ensure-ssh-include.py} "$HOME/.ssh/config" "${sshDropIn}"
  '';

  nixpkgs = {
    config = {
      allowUnfree = true;
    };
  };
}
