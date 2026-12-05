{
  config,
  pkgs,
  ...
}: {
  home = {
    username = "chris";
    homeDirectory = "/Users/chris";
    packages = [
      (pkgs.callPackage ../../pkgs/keyguard.nix {})
      (pkgs.callPackage ../../pkgs/vendored/rex-terminal.nix {})
    ];
  };

  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
  };

  programs.ssh.settings = {
    "*".IdentityAgent = config.sk.home.sshAgent.socketPath;
    hydrogen.ForwardAgent = true;
  };
  sk.home.sshAgent.enable = true;
}
