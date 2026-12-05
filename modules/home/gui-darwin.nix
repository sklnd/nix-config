{
  pkgs,
  lib,
  ...
}: {
  config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    xdg.configFile = {
      "rex/init.lua".source = ../../config/rex/init.lua;
      "sketchybar".source = ../../config/sketchybar;
    };
    programs.wezterm.enable = true;
    home.sessionPath = [
      # Temp hack until vscode is managed by home-manager
      "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/"
    ];
  };
}
