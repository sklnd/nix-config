{pkgs, ...}: let
  machineDefs = import ./system.nix {};
in {
  imports = [
    ./hardware-configuration.nix
    ../../modules/services/ssh.nix
    ../../modules/system/locale.nix
  ];

  # This machine loses its local console when kernel modesetting kicks in.
  boot.kernelParams = ["nomodeset"];
  boot.loader.grub = {
    enable = true;
    device = "/dev/disk/by-id/ata-Samsung_SSD_850_EVO_500GB_S3PTNF0JB93712H";
  };

  networking = {
    hostName = machineDefs.hostname;
    networkmanager.enable = true;
  };

  services.tailscale.enable = true;

  nix.settings.experimental-features = ["nix-command" "flakes"];

  users.users.chris = {
    isNormalUser = true;
    description = "Chris Skalenda";
    extraGroups = ["networkmanager" "wheel"];
    shell = pkgs.zsh;
    linger = true;
  };

  system.stateVersion = "26.11";
}
