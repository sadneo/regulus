{
  programs.foot = {
    enable = true;

    settings = {
      main = {
        font = "Aporetic Serif Mono:size=11,Symbols Nerd Font Mono:size=11";
        initial-color-theme = "light";
        gamma-correct-blending = "yes";
        resize-delay-ms = 0;
        utmp-helper = "none";
      };

      colors-light = {
        background = "fdf6e3";
        foreground = "657b83";

        cursor = "fdf6e3 586e75";

        selection-foreground = "657b83";
        selection-background = "eee8d5";

        # Original Solarized normal palette
        regular0 = "eee8d5";
        regular1 = "dc322f";
        regular2 = "859900";
        regular3 = "b58900";
        regular4 = "268bd2";
        regular5 = "d33682";
        regular6 = "2aa198";
        regular7 = "839496";

        # Matching high-contrast variants
        bright0 = "93a1a1";
        bright1 = "c92b28";
        bright2 = "748700";
        bright3 = "9f7800";
        bright4 = "1e7abd";
        bright5 = "bb2d73";
        bright6 = "238d85";
        bright7 = "586e75";
      };

      csd = {
        size = 0;
      };
    };
  };
}
