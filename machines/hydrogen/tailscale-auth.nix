_: {
  services.tailscale.authKeyFile = "/etc/secrets/tailscale-authkey";

  systemd.tmpfiles.rules = [
    "d /etc/secrets 0700 root root -"
  ];
}
