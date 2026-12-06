{config, ...}: let
  cfg = config.services.thelounge;
in {
  imports = [./tailscale-services.nix];

  services.tailscale.serviceUpstreams.thelounge = "http://${cfg.extraConfig.host}:${toString (cfg.extraConfig.port or cfg.port)}";

  services.thelounge = {
    enable = true;
    extraConfig = {
      host = "127.0.0.1";
      reverseProxy = true;
    };
  };

  systemd.services.thelounge.serviceConfig.User = "thelounge";
}
