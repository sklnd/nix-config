{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.tailscale;
  dependencies = ["tailscaled.service"] ++ lib.optional (cfg.authKeyFile != null) "tailscaled-autoconnect.service";
in {
  options.services.tailscale.serviceUpstreams = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = {};
    description = "Local upstream URLs by Tailscale Service name (without the svc: prefix).";
  };

  config.systemd.services.tailscale-serve = lib.mkIf (cfg.enable && cfg.serviceUpstreams != {}) {
    description = "Advertise Tailscale Services for local servers";
    after = dependencies;
    wants = dependencies;
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = "10s";
    };
    script = lib.concatStrings (lib.mapAttrsToList (name: upstream: ''
        ${pkgs.tailscale}/bin/tailscale serve --service=${lib.escapeShellArg "svc:${name}"} --https=443 --yes ${lib.escapeShellArg upstream}
      '')
      cfg.serviceUpstreams);
  };
}
