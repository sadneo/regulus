# Graphical workstation: sway (daily) and GNOME (fallback), plus the
# hardware and session plumbing a desktop needs.
{ config, lib, ... }:

{
  imports = [
    ./sway.nix
    ./gnome.nix
    ./fonts.nix
    ./input-method.nix
    ./audio.nix
    ./bluetooth.nix
    ./custom-packages
  ];

  options.regulus.desktop.enable = lib.mkEnableOption "the graphical desktop";

  config = lib.mkIf config.regulus.desktop.enable {
    programs.obs-studio = {
      enable = true;
      enableVirtualCamera = true;
    };

    services.udisks2.enable = true;
    services.upower.enable = true;
    services.flatpak.enable = true;
    services.languagetool.enable = true;
  };
}
