{
  config,
  lib,
  pkgs,
  ...
}: let
  metricsPort = 9108;
  python = pkgs.python3.withPackages (ps: [ps.pydantic]);
  dashboards = pkgs.writeTextDir "tempest.json" (builtins.toJSON (import ../../config/grafana/tempest.nix {
    timezone = config.time.timeZone;
  }));
in {
  systemd.services.tempest-exporter = {
    description = "Collect Tempest weather observations over UDP";
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${lib.getExe python} ${../../scripts/tempest_exporter.py} ${toString metricsPort} /var/lib/tempest-exporter/rain.sqlite3";
      DynamicUser = true;
      StateDirectory = "tempest-exporter";
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };

  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1";
    retentionTime = "365d";
    scrapeConfigs = [
      {
        job_name = "tempest";
        scrape_interval = "30s";
        static_configs = [{targets = ["127.0.0.1:${toString metricsPort}"];}];
      }
    ];
  };

  services.grafana.provision.dashboards.settings.providers = [
    {
      name = "tempest";
      type = "file";
      options.path = dashboards;
    }
  ];
}
