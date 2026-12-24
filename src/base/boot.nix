# GRUB on EFI, so os-prober can find the Windows install next to NixOS.
{
  boot.loader.systemd-boot.enable = false;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    useOSProber = true;
    device = "nodev";
    extraEntries = ''
      menuentry "UEFI Firmware Settings" --class setup {
        fwsetup
      }
    '';
  };
}
