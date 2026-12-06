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
      pkgs.bitwarden-desktop
      rex
    ];
  };

  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
  };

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
