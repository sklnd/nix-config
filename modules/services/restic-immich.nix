{
  config,
  lib,
  pkgs,
  ...
}: {
  services.restic.backups = {
    postgresql = {
      repository = "rest:http://helium.tail51d48.ts.net:8000/postgresql";
      environmentFile = config.sops.secrets.restic_environment.path;
      passwordFile = config.sops.secrets.restic_password.path;
      command = [
        (lib.getExe' pkgs.util-linux "runuser")
        "-u"
        "postgres"
        "--"
        (lib.getExe' config.services.postgresql.package "pg_dumpall")
        "--clean"
        "--if-exists"
      ];
      initialize = true;
      timerConfig = {
        OnCalendar = "01:30";
        Persistent = true;
        RandomizedDelaySec = "5m";
      };
    };

    immich = {
      repository = "rest:http://helium.tail51d48.ts.net:8000/immich";
      environmentFile = config.sops.secrets.restic_environment.path;
      passwordFile = config.sops.secrets.restic_password.path;
      paths = [(toString config.services.immich.mediaLocation)];
      initialize = true;
      timerConfig = {
        OnCalendar = "02:00";
        Persistent = true;
        RandomizedDelaySec = "5m";
      };
    };
  };

  sops.secrets = {
    restic_environment = {
      sopsFile = ../../secrets + "/restic-${config.networking.hostName}.yaml";
    };
    restic_password = {
      sopsFile = ../../secrets/restic.yaml;
    };
  };
}
