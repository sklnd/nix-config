{
  power.ups = {
    enable = true;
    ups.apc = {
      driver = "usbhid-ups";
      port = "auto";
    };
    upsd.listen = [{address = "127.0.0.1";}];
    # Read telemetry without triggering automatic shutdown.
    upsmon.enable = false;
  };
}
