{
  config,
  pkgs,
  ...
}: {
  home = {
    username = "chris";
    homeDirectory = "/home/chris";
    packages = with pkgs; [bitwarden-desktop noctalia];
  };

  xdg.configFile = {
    "hypr/hyprland.lua".source = ../../config/hypr/hyprland.lua;
    "hypr/hyprlock.conf".source = ../../config/hypr/hyprlock.conf;
    "hypr/hypridle.conf".source = ../../config/hypr/hypridle.conf;
  };

  programs.ssh.settings."*".IdentityAgent = config.sk.home.sshAgent.socketPath;
  sk.home.sshAgent = {
    enable = true;
    socketPath = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
  };
}
