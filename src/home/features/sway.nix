{
  config,
  lib,
  pkgs,
  host,
  machines,
  ...
}:

let
  machine = machines.${host};
  isLaptop = machine.role == "laptop";
  inherit (machine) vncOutput;

  remote-reapply = pkgs.writeShellApplication {
    name = "remote-reapply";
    # kanshi runs it with the systemd user PATH, which lacks swaymsg.
    text = ''
      export PATH=/run/wrappers/bin:/run/current-system/sw/bin:$PATH
      if systemctl --user -q is-active remote-mode; then
        exec ${remote-outputs}/bin/remote-outputs disable
      fi
    '';
  };

  wayvnc-start = pkgs.writeShellApplication {
    name = "wayvnc-start";
    text = ''
      addr=$(tailscale ip -4)
      exec wayvnc -o ${vncOutput} "$addr"
    '';
  };

  # Disabling (not powering off) moves the workspaces onto HEADLESS-1, where VNC can see them.
  remote-outputs = pkgs.writeShellApplication {
    name = "remote-outputs";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      action=$1
      if [ "$action" = disable ]; then
        sleep 1
        sel=.active
      else
        sel='(.active | not)'
      fi
      swaymsg -t get_outputs -r \
        | jq -r ".[] | select($sel and (.name | startswith(\"HEADLESS\") | not)) | .name" \
        | while read -r o; do swaymsg output "$o" "$action" || true; done
    '';
  };
in
{
  programs.i3status-rust = {
    enable = true;
    bars.default = {
      # top level settings
      settings = {
        icons_format = "<span font_family='Symbols Nerd Font'>{icon}</span>";
        theme.theme = "native";
        icons = {
          icons = "material-nf";
          overrides.backlight = [ "" ];
        };
      };

      # block definitions
      blocks = [
        {
          block = "custom";
          command = "$HOME/.local/bin/specialization";
          interval = 30;
          hide_when_empty = true;
        }
        {
          block = "load";
          format = " $icon $1m.eng(w:4) ";
        }
        {
          block = "memory";
          format = " $icon $mem_used.eng(prefix:Gi,width:4) ";
        }
      ]
      ++ (
        if isLaptop then
          [
            {
              block = "backlight";
              device = "intel_backlight";
              missing_format = "";
              cycle = [ 20 ];
            }
            {
              block = "battery";
              device = "DisplayDevice";
              driver = "upower";
              format = " $icon $percentage ";
              charging_format = " $icon $percentage ";
              not_charging_format = " $icon $percentage ";
              missing_format = "";
            }
          ]
        else
          [
            {
              block = "amd_gpu";
              format = " $icon $vram_used.eng(prefix:Gi,width:4) ";
            }
          ]
      )
      ++ [
        {
          block = "toggle";
          format = " $icon ";
          command_on = "systemctl --user start sway-idle-inhibit.service";
          command_off = "systemctl --user stop sway-idle-inhibit.service";
          command_state = "systemctl --user is-active --quiet sway-idle-inhibit.service && printf active";
          signal = 1;
          state_on = "good";
          state_off = "idle";
        }
        {
          block = "net";
          format = " $icon ";
        }
        {
          block = "sound";
          format = " $icon {$volume.eng(w:2) |}";
          step_width = 2;
          click = [
            {
              button = "left";
              cmd = "pavucontrol";
            }
            {
              button = "right";
              cmd = "wpctl set-mute @DEFAULT_SINK@ toggle";
            }
          ];
        }
        {
          block = "time";
          format = " $icon $timestamp.datetime(f:'%a %m/%d %l:%M:%S') ";
          interval = 1;
        }
      ];
    };
  };

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "Aporetic Serif Mono:size=14";
        icon-theme = config.gtk.iconTheme.name;
        icons-enabled = "yes";
        image-size-ratio = 1;
        hide-before-typing = "yes";
        lines = 10;
        width = 25;
        horizontal-pad = 10;
        dpi-aware = "no";
        gamma-correct = "yes";
      };
      border = {
        radius = 0;
      };
      colors = {
        background = "FFFCF0FF";
        text = "100F0FFF";
        prompt = "6F6E69FF";
        input = "100F0FFF";
        selection = "E6E4D9FF";
        selection-text = "100F0FFF";
        match = "24837BFF";
        selection-match = "24837BFF";
        border = "CECDC3FF";
      };
    };
  };

  # Profiles for the machine's own monitors (src/machines/registry.nix); Waka adds
  # its dock profiles in src/machines/waka/home.nix. A profile must name every
  # connected output, so Babel's include HEADLESS-1.
  services.kanshi = {
    enable = true;
    systemdTarget = "sway-session.target";
    settings =
      map
        (monitors: {
          profile = {
            name = if monitors == machine.monitors then host else "${host}-${(lib.head monitors).name}";
            outputs =
              map (m: {
                criteria = m.name;
                status = "enable";
                inherit (m) mode position;
              }) monitors
              ++ lib.optional (lib.hasPrefix "HEADLESS" vncOutput) {
                criteria = vncOutput;
                status = "enable";
              };
            # Applying a profile re-enables every output; keep remote mode's
            # physical monitors off (kanshi restarts on every Home Manager switch).
            exec = lib.optional (!isLaptop) "${remote-reapply}/bin/remote-reapply";
          };
        })
        (
          lib.unique [
            machine.monitors
            [ (lib.head machine.monitors) ]
          ]
        );
  };

  # Desktop capabilities. No tray: the bar has tray_output none.
  services.udiskie = {
    enable = true;
    tray = "never";
    settings = {
      program_options = {
        file_manager = "${pkgs.nemo}/bin/nemo";
      };
    };
  };

  systemd.user.services.sway-idle-inhibit = {
    Unit.Description = "Inhibit automatic Sway idle actions";
    Service = {
      Type = "simple";
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=idle --who=Sway --why=Keep\\x20awake ${pkgs.coreutils}/bin/sleep infinity";
    };
  };

  # Bound to sway-session.target, not graphical-session.target, so GNOME sessions don't start them.
  systemd.user.services.mako = {
    Unit = {
      Description = "Mako notification daemon";
      PartOf = [ "sway-session.target" ];
      After = [ "sway-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "org.freedesktop.Notifications";
      ExecStart = "${pkgs.mako}/bin/mako";
      ExecReload = "${pkgs.mako}/bin/makoctl reload";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "sway-session.target" ];
  };

  systemd.user.services.fcitx5 = {
    Unit = {
      Description = "Fcitx5 input method";
      PartOf = [ "sway-session.target" ];
      After = [ "sway-session.target" ];
    };
    Service = {
      # The system fcitx5 is the wrapped build with the addons from base.nix.
      ExecStart = "/run/current-system/sw/bin/fcitx5";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "sway-session.target" ];
  };

  systemd.user.services.bt-agent = {
    Unit = {
      Description = "Bluetooth pairing agent";
      PartOf = [ "sway-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.bluez-tools}/bin/bt-agent -c NoInputNoOutput";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "sway-session.target" ];
  };

  systemd.user.services.wayvnc = {
    Unit = {
      Description = "wayvnc VNC server on the Tailscale address";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Environment = "PATH=/run/wrappers/bin:/run/current-system/sw/bin";
      ExecStart = "${wayvnc-start}/bin/wayvnc-start";
      Restart = "always";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # swayidle skips lock and suspend while this is active (see ~/.config/sway/config).
  systemd.user.services.remote-mode = lib.mkIf (!isLaptop) {
    Unit = {
      Description = "Remote mode: physical monitors off, no sleep";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Environment = "PATH=/run/wrappers/bin:/run/current-system/sw/bin";
      ExecStart = "${pkgs.systemd}/bin/systemd-inhibit --what=sleep --who=Sway --why=Remote\\x20mode ${pkgs.coreutils}/bin/sleep infinity";
      ExecStartPost = "${remote-outputs}/bin/remote-outputs disable";
      ExecStopPost = "${remote-outputs}/bin/remote-outputs enable";
    };
  };

  ## Battery check
  systemd.user.services.battery-check = lib.mkIf isLaptop {
    Unit = {
      Description = "Check battery level and send notification";
    };
    Service = {
      Type = "oneshot";
      Environment = "PATH=/run/wrappers/bin:/run/current-system/sw/bin";
      ExecStart = "%h/.local/bin/battery-check";
    };
  };

  systemd.user.timers.battery-check = lib.mkIf isLaptop {
    Unit = {
      Description = "Run battery-check every minute";
    };
    Timer = {
      OnBootSec = "30s";
      OnUnitActiveSec = "1m";
      AccuracySec = "10s";
    };
    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
