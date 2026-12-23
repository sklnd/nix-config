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

  services.rex.enable = true;
  # Rex Rune rejects the Mac-only `wrap` argument to `pane.focus`.
  programs.rex.config =
    builtins.replaceStrings
    ["{ direction = direction, wrap = false }"]
    ["{ direction = direction }"]
    (builtins.readFile ../../config/rex/init.lua);

  xdg.configFile = {
    "hypr/hyprland.lua".source = ../../config/hypr/hyprland.lua;
  };

  programs.ssh.settings."*".IdentityAgent = config.sk.home.sshAgent.socketPath;
  sk.home.sshAgent = {
    enable = true;
    socketPath = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
  };
}
