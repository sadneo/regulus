# User configuration for sway lives in ~/.config/sway (managed by hand) and
# src/home/features/sway.nix (bar, launcher, outputs, session services).
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.regulus.desktop.enable {
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  # TODO: move most of this stuff to home-manager
  programs.sway = {
    enable = true;
    package = pkgs.swayfx;
    wrapperFeatures.gtk = true;
    extraPackages = with pkgs; [
      xterm
      kitty

      swaybg
      swayidle
      swaylock

      wl-clipboard
      bluez-tools
      brightnessctl
      fuzzel
      i3status-rust
      grim
      slurp
      mako
      libnotify
    ];
  };

  # Screen annotation overlay; `vellum toggle` is bound in ~/.config/sway/config.
  services.vellum.enable = true;

  # wlvncc can't recover from the dead socket a suspend leaves behind; reconnect after resume.
  powerManagement.powerDownCommands = "${pkgs.procps}/bin/pkill -x wlvncc || true";
}
