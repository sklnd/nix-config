{pkgs, ...}: {
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    withUWSM = true;
  };

  environment.systemPackages = with pkgs; [
    noctalia
    playerctl
    bibata-cursors
    wl-clipboard
  ];

  security.pam.services = {
    hyprland.enableGnomeKeyring = true;
  };
}
