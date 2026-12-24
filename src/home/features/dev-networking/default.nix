# Remote development from Waka: browser traffic for dev hosts goes through a
# SOCKS tunnel to Babel. Optionally, copied images are sent there too; that is
# off because it only helped OpenCode. See docs/features/dev-networking.md.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.regulus.dev-networking;
  socksEndpoint = "127.0.0.1:18180";
  pac = builtins.replaceStrings [ "@socksEndpoint@" ] [ socksEndpoint ] (
    builtins.readFile ./dev-networking.pac
  );
  # Avoid a missing PAC file: LibreWolf falls back to DIRECT if it cannot load it.
  pacUrl = "data:application/x-ns-proxy-autoconfig,${lib.escapeURL pac}";
  clipboardInputs = with pkgs; [
    libnotify
    openssh
    python3
    sway
    systemd
    wl-clipboard
    wtype
  ];
  # Watches copies and uploads images. The watcher calls itself back with `record`.
  clipboard-copy = pkgs.writeShellApplication {
    name = "dev-clipboard-copy";
    runtimeInputs = clipboardInputs;
    text = ''
      export DEV_CLIPBOARD_COMMAND="$0"
      exec python3 ${./dev-clipboard.py} "''${1:-watch}"
    '';
  };
  clipboard-paste = pkgs.writeShellApplication {
    name = "dev-clipboard-paste";
    runtimeInputs = clipboardInputs;
    text = ''
      exec python3 ${./dev-clipboard.py} paste
    '';
  };
in
{
  options.regulus.dev-networking = {
    enable = lib.mkEnableOption "the remote development tunnel";
    clipboard.enable = lib.mkEnableOption "sending copied images to Babel in dev mode";
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        # LibreWolf itself is enabled in src/home/librewolf.nix.
        programs.librewolf.policies.Preferences =
          lib.mapAttrs
            (_: value: {
              Value = value;
              Status = "locked";
            })
            {
              "network.proxy.type" = 2;
              "network.proxy.autoconfig_url" = pacUrl;
              "network.proxy.allow_hijacking_localhost" = true;
              "network.proxy.no_proxies_on" = "";
            };

        systemd.user.targets.dev-mode.Unit = {
          Description = "Remote development mode";
          Wants = [ "dev-socks.service" ];
        };

        systemd.user.services.dev-socks = {
          Unit = {
            Description = "Development SOCKS tunnel to Babel";
            PartOf = [ "dev-mode.target" ];
            StartLimitIntervalSec = 0;
          };
          Service = {
            Type = "exec";
            ExecStart = lib.concatStringsSep " " [
              "${pkgs.openssh}/bin/ssh -NT -S none"
              "-o BatchMode=yes -o StrictHostKeyChecking=yes"
              "-o ExitOnForwardFailure=yes -o ConnectTimeout=5"
              "-o ServerAliveInterval=15 -o ServerAliveCountMax=3"
              "-D ${socksEndpoint} babel"
            ];
            Restart = "always";
            RestartSec = "5s";
          };
        };
      }

      (lib.mkIf cfg.clipboard.enable {
        systemd.user.targets.dev-mode.Unit.Wants = [ "dev-clipboard-copy.service" ];

        systemd.user.services.dev-clipboard-copy = {
          Unit = {
            Description = "Send copied development images to Babel";
            Requisite = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
            PartOf = [
              "dev-mode.target"
              "graphical-session.target"
            ];
          };
          Service = {
            ExecStart = lib.getExe clipboard-copy;
            RuntimeDirectory = "dev-clipboard";
            RuntimeDirectoryMode = "0700";
            Restart = "on-failure";
            RestartSec = "5s";
          };
        };

        home.packages = [
          clipboard-copy
          clipboard-paste
        ];
      })
    ]
  );
}
