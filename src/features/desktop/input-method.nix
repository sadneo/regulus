# Chinese input through fcitx5. The user service that starts it under sway is
# in src/home/features/sway.nix.
{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.regulus.desktop.enable {
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        libsForQt5.fcitx5-qt
        fcitx5-gtk
        kdePackages.fcitx5-chinese-addons
        kdePackages.fcitx5-configtool
        fcitx5-pinyin-zhwiki
        fcitx5-mellow-themes
      ];
    };
  };
}
