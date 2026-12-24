# Look and feel, default applications, and launcher entries.
{
  config,
  lib,
  pkgs,
  host,
  ...
}:

{
  services.easyeffects.enable = true;

  # Preferences
  ## GTK theme, icons and cursor: the one source. The gtk module also writes
  ## them to dconf (org/gnome/desktop/interface), which GTK apps under sway
  ## read through the settings portal. ~/.config/sway/light.conf sets the
  ## same cursor on sway's seat; dark.conf is a kept-for-reference copy
  ## that still has its own gsettings block (see docs/regulus.md).
  gtk = {
    enable = true;
    theme = {
      name = "Orchis";
      package = pkgs.orchis-theme;
    };
    gtk4.theme = config.gtk.theme;
    iconTheme = {
      name = "Papirus-Light";
      package = pkgs.papirus-icon-theme;
    };
    colorScheme = "light";
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Ice";
    package = pkgs.bibata-cursors;
    size = 20;
    gtk.enable = true;
  };

  ## Gnome
  dconf.settings = {
    "org/gnome/desktop/input-sources" = {
      xkb-options = [
        "caps:escape_shifted_capslock"
        "lv3:ralt_switch"
      ];
    };
  };

  xdg.desktopEntries =
    let
      # The machine to view. getEnv is always "" in pure flake evaluation, so
      # this used to make Babel connect to itself.
      targetHost = if host == "babel" then "waka" else "babel";
    in
    {
      "vnc-remote" = {
        name = "Connect to ${targetHost}";
        genericName = "VNC Client";
        # -s: swayfx on Waka's i915 can't import wlvncc's GPU dmabufs
        # (EGL_BAD_MATCH), so the window stays black. Software rendering works.
        # Tripwires: wlvncc and swayfx (checks/tripwire-list.nix).
        exec = "${pkgs.wlvncc}/bin/wlvncc -s ${targetHost}";
        icon = "display";
        type = "Application";
        terminal = false;
        categories = [
          "Network"
          "RemoteAccess"
        ];
      };
    };

  ## XDG mime types
  xdg.mimeApps = {
    enable = true;

    defaultApplications = {
      # add applications here like
      # "image/jpeg" = "librewolf.desktop";
    }
    // (lib.genAttrs [
      "image/jpeg"
      "image/png"
      "image/gif"
      "image/webp"
      "image/svg+xml"
      "image/bmp"
      "image/tiff"
      "image/avif"
      "image/x-icon"

      "text/html"
      "application/x-ipynb+json"
      "application/pdf"
      "x-scheme-handler/http"
      "x-scheme-handler/https"
      "x-scheme-handler/about"
      "x-scheme-handler/unknown"

      # Videos
      "video/mp4" # .mp4 (Most common)
      "video/webm" # .webm (Modern web standard)
      "video/ogg" # .ogv (Open standard)
      "video/x-matroska" # .mkv (Common for high-quality local rips)
      "video/quicktime" # .mov (Apple devices)
      "video/x-msvideo" # .avi (Legacy windows)
    ] (_: "librewolf.desktop"));
  };
}
