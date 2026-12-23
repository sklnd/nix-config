{
  config,
  pkgs,
  ...
}: {
  home = {
    username = "chris";
    homeDirectory = "/home/chris";
    packages = with pkgs; [bitwarden-desktop];
  };

  xdg.configFile = {
    "hypr/hyprland.lua".source = ../../config/hypr/hyprland.lua;
  };

  programs.ssh.settings."*".IdentityAgent = config.sk.home.sshAgent.socketPath;
  sk.home.sshAgent = {
    enable = true;
    socketPath = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
  };
}
