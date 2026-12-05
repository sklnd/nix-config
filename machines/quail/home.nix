{
  config,
  lib,
  pkgs,
  ...
}: let
  rex = pkgs.callPackage ../../pkgs/vendored/rex-terminal.nix {};
in {
  home = {
    username = "chris";
    homeDirectory = "/Users/chris";
    packages = [
      (pkgs.callPackage ../../pkgs/keyguard.nix {})
      rex
    ];
  };

  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
    defaults."com.superlogical.rex" = {
      "Workspace.sshAgentChoice" = "custom";
      "Workspace.sshAgentCustomPath" = config.sk.home.sshAgent.socketPath;
    };
  };

  launchd.agents.rex-hydrogen-agent = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe rex)
        "--server"
        "ssh://chris@hydrogen"
        "--autostart=false"
        "forward"
        "ssh-agent"
        "--agent"
        config.sk.home.sshAgent.socketPath
      ];
      KeepAlive = true;
      ThrottleInterval = 30;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rex-hydrogen-agent.log";
    };
  };

  programs.ssh.settings = {
    "*".IdentityAgent = config.sk.home.sshAgent.socketPath;
    hydrogen = {
      ForwardAgent = config.sk.home.sshAgent.socketPath;
      ServerAliveInterval = 30;
    };
  };
  sk.home.sshAgent.enable = true;
}
