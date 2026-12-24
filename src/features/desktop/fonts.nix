{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.regulus.desktop.enable {
  fonts = {
    packages = with pkgs; [
      aporetic-bin
      iosevka-bin
      iosevka-comfy.comfy
      jetbrains-mono
      fira-mono

      font-awesome
      pkgs.nerd-fonts.symbols-only

      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif

      geist-font
    ];
    fontconfig = {
      defaultFonts = {
        serif = [
          "Noto Serif"
          "Noto Serif CJK SC"
        ];
        sansSerif = [
          "Noto Sans"
          "Noto Sans CJK SC"
        ];
        monospace = [ "Aporetic Serif Mono" ];
      };
    };
  };
}
