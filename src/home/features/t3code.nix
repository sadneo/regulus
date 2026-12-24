# T3 Code client everywhere; the backend runs on one machine and the others
# connect to it over Tailscale.
{
  config,
  host,
  lib,
  machines,
  pkgs,
  pkgs-unstable,
  ...
}:
let
  cfg = config.regulus.t3code;

  # Don't bundle Codex into T3's PATH. T3 then finds codex, claude and opencode
  # on the Home Manager profile's PATH (as does the backend service), so it runs
  # the same versions as the terminal, even if one is later pinned elsewhere.
  t3code = pkgs-unstable.t3code.override { enableCodex = false; };

  # The backend machine's own T3 desktop reaches the systemd backend as a
  # remote environment, so "Open in VS Code" emits
  # vscode://vscode-remote/ssh-remote+aidan@<host>... links even locally.
  # Open those locally instead of SSHing to ourselves.
  vscodeUrlHandler = pkgs.writeShellApplication {
    name = "t3-vscode-url-handler";
    text = ''
      code=${lib.getExe' pkgs-unstable.vscode "code"}
      url=''${1:-}
      prefix='vscode://vscode-remote/ssh-remote+'

      decode() { printf '%b' "''${1//%/\\x}"; }

      if [[ $url == "$prefix"* ]]; then
        rest=''${url#"$prefix"}
        authority=$(decode "''${rest%%/*}")
        path=/''${rest#*/}
        [[ $rest == */* ]] || path=/
        remoteHost=''${authority##*@}
        case "''${remoteHost,,}" in
          ${host} | ${host}.local | ${host}.tail936b48.ts.net | localhost | 127.0.0.1)
            # Path segments are percent-encoded, so a raw :L:C suffix is the cursor.
            if [[ $path =~ ^(.*):([0-9]+):([0-9]+)$ ]]; then
              exec "$code" --goto "$(decode "''${BASH_REMATCH[1]}"):''${BASH_REMATCH[2]}:''${BASH_REMATCH[3]}"
            fi
            exec "$code" "$(decode "$path")"
            ;;
        esac
      fi

      exec "$code" --open-url "$@"
    '';
  };
in
{
  options.regulus.t3code.server.enable =
    lib.mkEnableOption "the T3 Code backend on this machine's Tailscale address";

  config = {
    home.packages = [ t3code ];

    xdg.desktopEntries = lib.mkIf cfg.server.enable {
      t3-vscode-url-handler = {
        name = "VS Code URL Handler (local for ${host})";
        exec = "${lib.getExe vscodeUrlHandler} %U";
        icon = "vscode";
        type = "Application";
        noDisplay = true;
        mimeType = [ "x-scheme-handler/vscode" ];
      };
    };

    xdg.mimeApps.defaultApplications = lib.mkIf cfg.server.enable {
      "x-scheme-handler/vscode" = "t3-vscode-url-handler.desktop";
    };

    systemd.user.services.t3code = lib.mkIf cfg.server.enable {
      Unit = {
        Description = "T3 Code backend (Tailscale only)";
        StartLimitIntervalSec = 0;
      };
      Service = {
        ExecStart = "${t3code}/bin/t3 serve --host ${machines.${host}.tailscaleIp} --port 3773";
        Environment = "PATH=${config.home.profileDirectory}/bin:/run/current-system/sw/bin";
        Restart = "on-failure";
        RestartSec = "5s";
        # t3 serve prints a one-time admin pairing token to stdout at startup.
        StandardOutput = "null";
        StandardError = "journal";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
