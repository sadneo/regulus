# Waka: laptop (Intel graphics, hibernate to a swapfile).
{ pkgs, ... }:

{
  imports = [
    ./hardware.nix
    ../../base
  ];

  networking.hostName = "waka";

  regulus = {
    desktop.enable = true;
    gaming.enable = true;
    onepassword.enable = true;
    protonvpn.enable = true;
    containers.enable = true;
    bootvine.enable = true;
    networking.profile = "sensible";
    networking.specialisations = [ "paranoid" ];
  };

  # Load the GPU driver in the initrd so bootvine doesn't start on the
  # firmware framebuffer and flicker when i915 takes over.
  boot.initrd.kernelModules = [ "i915" ];

  # Serial devices (microcontrollers).
  users.users.aidan.extraGroups = [ "dialout" ];

  # Power options
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandlePowerKey = "hibernate";
    HandlePowerKeyLongPress = "poweroff";
  };
  boot.kernelParams = [
    "quiet"
    "resume_offset=4128768"
  ];
  boot.resumeDevice = "/dev/disk/by-uuid/52363842-bbe3-4a4e-9d56-aec7c7a16c63";
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 33409;
    }
  ];

  networking.networkmanager.wifi = {
    powersave = true;
    macAddress = "preserve";
  };

  services.openssh.settings.AllowUsers = [ "aidan" ];

  # Manage VMs on Babel over SSH.
  environment.systemPackages = [ pkgs.virt-manager ];

  # Graphics
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
      intel-compute-runtime
    ];
  };
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?
}
