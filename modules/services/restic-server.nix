{
  config,
  lib,
  ...
}: let
  cfg = config.sk.services.resticServer;
  sopsFile = ../../secrets + "/restic-${config.networking.hostName}.yaml";
  repositoryPath = repo: "${config.services.restic.server.dataDir}/${repo}";
  maintenanceJobs = repo: [
    {
      name = "${repo}-prune";
      value = {
        repository = repositoryPath repo;
        passwordFile = config.sops.secrets.restic_password.path;
        user = "restic";
        pruneOpts = ["--keep-daily 90"];
        timerConfig = {
          OnCalendar = "*-*-15 18:00:00";
          Persistent = true;
          RandomizedDelaySec = "5m";
        };
      };
    }
    {
      name = "${repo}-check";
      value = {
        repository = repositoryPath repo;
        passwordFile = config.sops.secrets.restic_password.path;
        user = "restic";
        checkOpts = ["--read-data-subset=10%"];
        timerConfig = {
          OnCalendar = "Sun *-*-* 12:00:00";
          Persistent = true;
          RandomizedDelaySec = "5m";
        };
      };
    }
  ];
in {
  options.sk.services.resticServer.maintenanceRepositories = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [];
    description = "Repository subdirectories under the restic server data directory to prune monthly (keep 90 daily snapshots) and check weekly.";
  };

  config = {
    services.restic.server = {
      enable = true;
      dataDir = "/data/backups/restic";
      listenAddress = "8000";
      appendOnly = true;
      htpasswd-file = config.sops.secrets.restic_server_htpasswd.path;
    };

    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [8000];

    systemd.tmpfiles.rules = [
      "d /data/backups 0755 root root -"
      "d /data/backups/restic 0700 restic restic -"
    ];

    sops.secrets = {
      restic_server_htpasswd = {
        inherit sopsFile;
        owner = "restic";
        group = "restic";
        mode = "0400";
        restartUnits = ["restic-rest-server.service"];
      };
      restic_password = {
        sopsFile = ../../secrets/restic.yaml;
        owner = "restic";
        group = "restic";
        mode = "0400";
      };
    };

    services.restic.backups = lib.listToAttrs (
      lib.concatMap maintenanceJobs cfg.maintenanceRepositories
    );
  };
}
