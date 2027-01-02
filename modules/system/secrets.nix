{
  config,
  lib,
  ...
}: let
  secretHosts = ["helium" "hydrogen" "lithium"];
  testSecretHosts = ["helium" "hydrogen"];
in {
  config = lib.mkIf (builtins.elem config.networking.hostName secretHosts) {
    sops = {
      age.keyFile = "/var/lib/sops-nix/key.txt";
      defaultSopsFile = ../../secrets/secrets.yaml;
      secrets = lib.mkIf (builtins.elem config.networking.hostName testSecretHosts) {
        disposable = {};
      };
    };
  };
}
