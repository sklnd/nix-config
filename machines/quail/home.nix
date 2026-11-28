{pkgs, ...}: {
  home = {
    username = "chris";
    homeDirectory = "/Users/chris";
    packages = [(pkgs.callPackage ../../pkgs/keyguard.nix {})];
  };

  targets.darwin = {
    linkApps.enable = false;
    copyApps.enable = true;
  };

  sk.home.sshAgent.enable = true;
}
