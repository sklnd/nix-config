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

  # Rex forwards per session; the default target is ambiguous with multiple sessions.
  launchd.agents = lib.genAttrs ["rex-hydrogen-ideation" "rex-hydrogen-misty-mesa"] (name: {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe rex)
        "--server"
        "ssh://chris@hydrogen"
        "--autostart=false"
        "forward"
        "ssh-agent"
        "--session"
        (lib.removePrefix "rex-hydrogen-" name)
        "--agent"
        config.sk.home.sshAgent.socketPath
      ];
      KeepAlive = true;
      ThrottleInterval = 30;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/${name}.log";
    };
  });

  programs.ssh.settings = {
    "*".IdentityAgent = config.sk.home.sshAgent.socketPath;
    hydrogen = {
      ForwardAgent = config.sk.home.sshAgent.socketPath;
      ServerAliveInterval = 30;
    };
  };
  sk.home.sshAgent.enable = true;
}
