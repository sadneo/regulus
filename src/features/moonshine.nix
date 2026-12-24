# Moonshine: headless game streaming for Moonlight clients. Games run in their
# own virtual session, not on the desktop. Reachable over Tailscale only
# (tailscale0 is trusted; the paranoid profile blocks mDNS, so add the host in
# Moonlight by name or IP). To pair, click Moonshine's notification, or open
# the http://<host>:47989/pin?uniqueid=... URL from `journalctl -u moonshine`
# (bare /pin can't submit the PIN).
{
  config,
  lib,
  pkgs,
  ...
}:

let
  steam = config.programs.steam.package;

  # Moonshine opens the PIN page from its notification with xdg-open. As a
  # system service it has no desktop environment, so hand the URL to the user's
  # systemd manager, which has the sway session's environment and default browser.
  sessionXdgOpen = pkgs.writeShellScriptBin "xdg-open" ''
    exec ${lib.getExe' pkgs.systemd "systemd-run"} --user --collect --quiet \
      -- /run/current-system/sw/bin/xdg-open "$@"
  '';
in
{
  options.regulus.moonshine.enable = lib.mkEnableOption "the Moonshine game streaming server";

  config = lib.mkIf config.regulus.moonshine.enable {
    services.moonshine = {
      enable = true;
      user = "aidan";
      extraPackages = [
        steam
        sessionXdgOpen
      ];
      settings = {
        name = config.networking.hostName;
        # Only one Steam can run at a time: close it on the desktop first.
        application = [
          {
            title = "Steam";
            command = [
              "steam"
              "-bigpicture"
            ];
          }
        ];
        application_scanner = [
          {
            type = "steam";
            library = "$HOME/.local/share/Steam";
            command = [
              "steam"
              "-bigpicture"
              "steam://rungameid/{game_id}"
            ];
          }
        ];
      };
    };
  };
}
