_: let
  machineDefs = import ./system.nix {};
in {
  imports = [
    ./hardware-configuration.nix

    ../../modules/system/boot-nixos.nix
    ../../modules/system/ip-forwarding.nix
    ../../modules/system/locale.nix
    ../../modules/system/networking-nixos.nix
    ../../modules/system/nix.nix
    ../../modules/system/users.nix

    ../../modules/services/grafana.nix
    ../../modules/services/home-assistant.nix
    ../../modules/services/plex.nix
    # ../../modules/services/prometheus.nix
    ../../modules/services/ssh.nix
    ../../modules/services/tailscale-services.nix
    ../../modules/services/tempest.nix
    ../../modules/services/the-lounge.nix
    ../../modules/services/xserver.nix

    ../../modules/hardware/bluetooth.nix
    ../../modules/hardware/ups.nix
  ];

  networking = {
    hostName = machineDefs.hostname;
    firewall.interfaces = {
      enp1s0.allowedUDPPorts = [50222];
      wlo1.allowedUDPPorts = [50222];
    };
  };

  # Start the personal Rex service at boot and keep it running after logout.
  users.users.chris.linger = true;

  system.stateVersion = "24.11";
}
