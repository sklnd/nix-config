{pkgs, ...}: {
  home.packages = with pkgs;
    [
      bat
      btop
      ncdu
      slides
      tailscale
    ]
    # macos specific
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      mole-cleaner
    ]
    # nixos-specific
    ++ lib.optionals (!stdenv.hostPlatform.isDarwin) [
      bluetui
    ];
}
