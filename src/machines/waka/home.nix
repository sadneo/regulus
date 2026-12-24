{
  imports = [ ../../home ];

  regulus.dev-networking.enable = true;

  programs.firefox-rice.profile = "txeqxswd.default";

  # Dock and external-monitor profiles. The laptop-only profile comes from
  # src/machines/registry.nix (src/home/features/sway.nix).
  services.kanshi.settings = [
    {
      profile.name = "docked";
      profile.outputs = [
        {
          criteria = "eDP-1";
          status = "enable";
          mode = "1920x1080@60.012Hz";
          position = "0,360";
        }
        {
          criteria = "DP-1";
          status = "enable";
          mode = "2560x1440@143.973Hz";
          position = "1920,0";
        }
      ];
    }
    {
      profile.name = "hdmi";
      profile.outputs = [
        {
          criteria = "eDP-1";
          status = "enable";
          mode = "1920x1080@60.012Hz";
          position = "0,1080";
        }
        {
          criteria = "HDMI-A-2";
          status = "enable";
          mode = "1920x1080@120Hz";
          position = "0,0";
        }
      ];
    }
  ];
}
