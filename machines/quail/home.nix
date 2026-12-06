{
  config,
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

  # Reuse OpenSSH agent forwarding without a separate login for every Rex session.
  launchd.agents.rex-hydrogen-agent = {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/ssh"
        # Let sshd's terminal hangup stop the remote sleep on disconnect.
        "-tt"
        "-o"
        "BatchMode=yes"
        "-o"
        "ConnectTimeout=10"
        "chris@hydrogen"
        ''
          test -S "$SSH_AUTH_SOCK" || { echo "Hydrogen did not receive an SSH agent socket" >&2; exit 1; }
          ln -sfnT -- "$SSH_AUTH_SOCK" "''${XDG_RUNTIME_DIR:?}/quail-ssh-agent.sock" && exec sleep infinity
        ''
      ];
      KeepAlive = true;
      ThrottleInterval = 300;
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
