{config, ...}: {
  imports = [./tailscale-services.nix];

  services.immich = {
    enable = true;
    host = "127.0.0.1";
  };

  services.tailscale.serviceUpstreams.immich = "http://${config.services.immich.host}:${toString config.services.immich.port}";
}
