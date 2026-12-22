# Upgrade grouse to Aurora Silicon without reinstalling

**Status: waiting for checks on grouse.** Boot the existing Asahi NixOS install first. The plan is to replace the vendored Apple Silicon module with [Aurora's hardware-only module][modules], keeping the existing root filesystem, `/boot` EFI System Partition (ESP), systemd-boot, desktop, and `system.stateVersion`. Don't run Aurora's `upgrade.sh`: it expects the ESP at `/boot/efi`.

## 1. Check the running Asahi install

These commands are read-only. A missing file in the `ls` output is useful information.

```sh
tr -d '\000' </proc/device-tree/model; echo
uname -r
findmnt --mountpoint /boot
sudo ls -l /boot/vendorfw/firmware.cpio \
  /boot/m1n1/boot.bin \
  /boot/EFI/nixos/.extra-files/m1n1/boot.bin
```

- Confirm `/boot` is mounted as the ESP before interpreting the file checks.
- If `/boot/vendorfw/firmware.cpio` is missing, the old `/boot/asahi` firmware files aren't a substitute. Use Asahi's [Rebuild vendor firmware package][firmware] action for the **existing** installation, then verify the archive on `/boot` before removing the old module.
- Back up the ESP, including `/boot/m1n1/boot.bin`, off the ESP before any bootloader changes. Make sure the backup is reachable from recovery if Linux won't boot. Keep the known-good NixOS generation.

## 2. Build the candidate without activating it

In `flake.nix`, add `aurora` to the `outputs` arguments and add this entry to `inputs`:

```nix
aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";
```

Leave Aurora's own Nixpkgs pin alone. Replace only the `grouse` entry under `nixosConfigurations`:

```nix
grouse = (buildNixosSystemConfig hostConfigurations.grouse).extendModules {
  modules = [aurora.nixosModules.hardware];
};
```

Remove `./apple-silicon-support` from `machines/grouse/configuration.nix`'s imports. Keep `hardware-configuration.nix` and `modules/system/boot-asahi.nix`. Don't add Aurora's `default`, `image`, or `installed` modules for this hardware-only migration.

On grouse, from the checkout:

```sh
nix flake lock
nixos-rebuild build --flake .#grouse
```

This builds the candidate (including the existing DisplayLink/EVDI configuration) without updating the boot menu. It doesn't prove the kernel will boot or the dock will work.

## 3. Verify Stage 2 before deploying

**Stop here unless the existing m1n1 Stage 2 and its device trees are confirmed compatible with the selected Aurora kernel.** The hardware-only module doesn't manage Stage 2. If compatibility is unknown or a Stage 2 upgrade is needed, work out the supported boot-chain update and recovery path separately. Don't assume the old systemd-boot entry will help if Stage 2 doesn't load.

If keeping the existing Stage 2, check the two similarly named files:

| Path | What to do |
| --- | --- |
| `/boot/m1n1/boot.bin` | Keep it. This is the actual Stage 2 binary. |
| `/boot/EFI/nixos/.extra-files/m1n1/boot.bin` | If present, remove **only this marker** immediately before the first bootloader-writing rebuild after dropping the vendored module. |

The vendored module registers Stage 2 as a systemd-boot extra file. The [systemd-boot builder][builder] uses the marker to delete the old payload before copying new extras, so leaving the marker can remove the working boot binary. Rebuilding the old configuration can recreate the marker.

Once compatibility, the firmware archive, and the backup are checked, install the new generation for the next boot:

```sh
sudo nixos-rebuild boot --flake .#grouse
```

Before rebooting, verify that the command succeeded, `/boot/m1n1/boot.bin` is still present and matches the backup, and systemd-boot lists both the new and known-good generations. After reboot, check Wi-Fi, graphics, audio, and DisplayLink before pruning the fallback.

[modules]: https://github.com/aurora-silicon/nixos-aurora/blob/channel-testing/docs/modules.md
[firmware]: https://asahilinux.org/2026/04/progress-report-7-0/
[builder]: https://github.com/NixOS/nixpkgs/blob/34fa3d5f9f53a4d2293b8ab756dfb4800c3ddccb/nixos/modules/system/boot/loader/systemd-boot/systemd-boot-builder.py
