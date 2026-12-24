# Babel: desktop workstation and home server (AMD GPU, btrfs, Windows dual boot).
{ pkgs, ... }:

{
  imports = [
    ./hardware.nix
    ../../base
  ];

  networking.hostName = "babel";

  regulus = {
    desktop.enable = true;
    gaming.enable = true;
    onepassword.enable = true;
    containers.enable = true;
    virtualbox.enable = true;
    libvirt.enable = true;
    llama-cpp.enable = true;
    server.enable = true;
    moonshine.enable = true;
    bootvine.enable = true;
    networking.profile = "sensible";
  };

  boot.initrd.kernelModules = [ "amdgpu" ];

  # btrfs: compression and fewer writes.
  fileSystems."/" = {
    options = [
      "subvol=@"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/home" = {
    options = [
      "subvol=@home"
      "compress=zstd"
      "noatime"
    ];
  };

  # Windows/game drive: modern kernel driver and usable permissions.
  fileSystems."/mnt/windows" = {
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "nofail"
      "windows_names"
    ];
  };

  # Graphics
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      rocmPackages.clr.icd # Essential for ROCm/OpenCL support
    ];
  };
  hardware.amdgpu.opencl.enable = true;

  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc
    zlib
    glib
  ];

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?
}
