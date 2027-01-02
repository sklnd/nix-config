{
  config,
  lib,
  pkgs,
  ...
}: let
  rex = pkgs.callPackage ../../pkgs/vendored/rex-terminal.nix {};
  python = pkgs.python3.withPackages (ps: [ps.pydantic]);
in {
  home = {
    username = "chris";
    homeDirectory = "/Users/chris";
    packages = [
      pkgs.bitwarden-desktop
      rex
    ];

    sessionVariables.SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
  };

  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
  };

  launchd.agents = lib.listToAttrs (map (host:
    lib.nameValuePair "rex-${host}-forward" {
      enable = true;
      config = {
        ProgramArguments = [
          (lib.getExe python)
          "${../../scripts/rex_ssh_agent.py}"
          (lib.getExe rex)
          config.sk.home.sshAgent.socketPath
          host
        ];
        KeepAlive = true;
        ThrottleInterval = 30;
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rex-${host}-forward.log";
      };
    }) ["helium" "hydrogen" "lithium"]);

  programs.ssh.settings = {
    "*".IdentityAgent = config.sk.home.sshAgent.socketPath;
    hydrogen = {
      ForwardAgent = true;
      ServerAliveInterval = 30;
    };
  };
  sk.home.sshAgent = {
    enable = true;
    socketPath = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
  };
}
