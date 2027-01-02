{pkgs, ...}: let
  machineDefs = import ./system.nix {};
in {
  imports = [
    ./hardware-configuration.nix
    ../../modules/services/jellyfin.nix
    ../../modules/services/restic-server.nix
    ../../modules/services/ssh.nix
    ../../modules/system/boot-nixos.nix
    ../../modules/system/locale.nix
    ../../modules/system/nix.nix
  ];

  sk.services.resticServer.maintenanceRepositories = ["immich" "postgresql"];

  networking = {
    hostName = machineDefs.hostname;
    networkmanager.enable = true;
  };

  services.tailscale.enable = true;

  # Mount the existing whole-disk filesystem; don't boot normally without it.
  fileSystems."/data" = {
    device = "/dev/disk/by-uuid/30cff9ae-d213-4eab-9318-6d1acd3fdd60";
    fsType = "ext4";
  };

  users.users.chris = {
    isNormalUser = true;
    description = "Chris Skalenda";
    extraGroups = ["networkmanager" "wheel"];
    shell = pkgs.zsh;
    linger = true;
  };

  system.stateVersion = "26.11";
}
