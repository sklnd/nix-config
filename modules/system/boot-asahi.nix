_: {
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        # U-Boot does not support switching console modes.
        consoleMode = "0";
      };
      efi.canTouchEfiVariables = false;
    };
    initrd = {
      kernelModules = [
        "evdi"
      ];
    };
  };
}
