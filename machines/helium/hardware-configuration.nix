{
  lib,
  modulesPath,
  ...
}: {
  imports = [(modulesPath + "/installer/scan/not-detected.nix")];

  boot.initrd.availableKernelModules = ["nvme"];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/27d8c000-5e86-4a21-8233-6deff7e95d31";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/F647-F28B";
    fsType = "vfat";
    options = ["fmask=0077" "dmask=0077"];
  };

  swapDevices = [
    {device = "/dev/disk/by-uuid/31e17e5f-382c-4b5e-ad6f-321737004863";}
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
