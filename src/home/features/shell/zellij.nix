# Zellij with zjstatus (patched), autolock, and session resurrection.
# Tests: test-zellij-*.py in this directory.
{
  config,
  pkgs,
  host,
  ...
}:

let
  resurrect = "${config.xdg.dataHome}/zellij/resurrect";
  zjstatus = pkgs.zellijPlugins.wrapper "zjstatus" (
    pkgs.zellijPlugins.zjstatus.unwrapped.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./zjstatus-tabs.patch ];
    })
  );
in
{
  xdg.dataFile."zellij/resurrect" = {
    executable = true;
    text =
      builtins.replaceStrings
        [ "@fish@" "@direnv@" "@base64@" "@runner@" ]
        [ "${pkgs.fish}/bin/fish" "${pkgs.direnv}/bin/direnv" "${pkgs.coreutils}/bin/base64" resurrect ]
        (builtins.readFile ./zellij-resurrect.fish);
  };

  xdg.dataFile."zellij/rename" = {
    executable = true;
    text = ''
      #!/usr/bin/env fish
      set -l target $argv[1]
      set -l label (string ucfirst $target)
      read -P "$label: " name; or exit

      if test -n "$name"
        zellij action rename-$target "$name"
      else if test "$target" = tab
        zellij action rename-tab ""
      end
    '';
  };

  programs.zellij = {
    enable = true;

    # Home Manager links each to zellij/plugins/<name>.wasm, defines an alias
    # under `plugins`, and loads it at startup via `load_plugins`.
    plugins = [
      pkgs.zellijPlugins.autolock
      zjstatus
    ];

    settings = {
      default_layout = "default";
      default_mode = "normal";
      theme = "solarized-light-readable";
      pane_frames = false;
      mouse_mode = true;

      scroll_buffer_size = 10000;

      # Don't set copy_command = "wl-copy".
      # Leaving copy_command unset lets Zellij use OSC52,
      # which is much nicer over SSH.
      copy_clipboard = "system";

      show_startup_tips = false;
      show_release_notes = false;

      # Zellij already enables session serialization by default,
      # but make the intended behavior explicit.
      session_serialization = true;
      serialize_pane_viewport = true;
      post_command_discovery_hook = "${pkgs.fish}/bin/fish --no-config ${resurrect} --discover";

      auto_layout = true;

      # Merged into the alias Home Manager defines for the plugin.
      plugins.autolock = {
        is_enabled = true;
        # Command queries also run the resurrection hook. Match its
        # encoded " env ZELLIJ_NVIM_RESURRECT=1 nvim" payload as well.
        lock_regex = "^nvim$|/zellij/resurrect IGVudiBaRUxMSUpfTlZJTV9SRVNVUlJFQ1Q9MSBudmlt$";
      };
    };

    extraConfig = ''
      themes {
        solarized-light-readable {
          fg      "#839496"
          bg      "#eee8d5"

          black   "#eee8d5"
          red     "#dc322f"
          green   "#859900"
          yellow  "#b58900"
          blue    "#268bd2"
          magenta "#d33682"
          cyan    "#2aa198"
          white   "#839496"
          orange  "#cb4b16"
        }
      }

      keybinds clear-defaults=true {
        /*
         * NORMAL MODE
         *
         * Used for shells and ordinary terminal programs.
         * This is where Zellij gets the full keyboard namespace.
         */
        normal {
          bind "Ctrl g" { SwitchToMode "locked"; }
          // ---- Pane navigation ----
          bind "Alt h" { MoveFocus "Left"; }
          bind "Alt j" { MoveFocus "Down"; }
          bind "Alt k" { MoveFocus "Up"; }
          bind "Alt l" { MoveFocus "Right"; }

          // ---- Tab movement ----
          bind "Alt Shift h" { MoveTab "Left"; }
          bind "Alt Shift l" { MoveTab "Right"; }

          // ---- Pane resize ----
          bind "Ctrl Alt h" { Resize "Left"; }
          bind "Ctrl Alt j" { Resize "Down"; }
          bind "Ctrl Alt k" { Resize "Up"; }
          bind "Ctrl Alt l" { Resize "Right"; }

          // ---- Pane management ----
          bind "Alt n" { NewPane; }
          bind "Alt c" { CloseFocus; }
          bind "Alt Shift f" { ToggleFocusFullscreen; }
          bind "Alt p" { TogglePaneEmbedOrFloating; }

          // ---- Scrollback ----
          bind "Alt u" { HalfPageScrollUp; }
          bind "Alt d" { HalfPageScrollDown; }

          // ---- Extra ----
          bind "Alt r" {
            Run "${config.xdg.dataHome}/zellij/rename" "tab" {
              floating true
              borderless true
              width "48"
              height "3"
              close_on_exit true
            }
          }
          bind "Alt Shift r" {
            Run "${config.xdg.dataHome}/zellij/rename" "session" {
              floating true
              borderless true
              width "48"
              height "3"
              close_on_exit true
            }
          }
          bind "Alt Shift c" { CloseTab; }
          bind "Alt Shift e" { EditScrollback; }
        }

        /*
         * LOCKED MODE
         *
         * zellij-autolock switches here while Neovim is focused.
         *
         * There are intentionally no Neovim-conflicting bindings
         * here. Anything not in shared_among below is sent straight
         * through to Neovim.
         */
        locked {
          bind "Ctrl g" { SwitchToMode "normal"; }
        }

        /*
         * GLOBAL ZELLIJ NAMESPACE
         *
         * These work even while Neovim owns the keyboard.
         */
        shared_among "normal" "locked" {
          bind "Alt 1" { GoToTab 1; }
          bind "Alt 2" { GoToTab 2; }
          bind "Alt 3" { GoToTab 3; }
          bind "Alt 4" { GoToTab 4; }
          bind "Alt 5" { GoToTab 5; }
          bind "Alt 6" { GoToTab 6; }
          bind "Alt 7" { GoToTab 7; }
          bind "Alt 8" { GoToTab 8; }
          bind "Alt 9" { GoToTab 9; }
          bind "Alt 0" { GoToTab 10; }

          bind "Alt t" { NewTab; }

          bind "Alt Shift d" { Detach; }
        }
      }
    '';

    layouts.default = ''
      layout {
        default_tab_template {
          pane size=1 borderless=true {
            plugin location="zjstatus" {
              format_left  "{mode}{tabs}"
              format_right "#[fg=#839496,bg=#eee8d5] {command_ssh_prefix}{session} "
              format_space "#[bg=#eee8d5]"

              mode_normal "#[fg=#839496,bg=#eee8d5] N "
              mode_locked "#[fg=#839496,bg=#eee8d5] L "
              mode_default_to_mode "normal"

              tab_normal "#[fg=#839496,bg=#eee8d5] {index}:{name} "
              tab_active "#[fg=#586e75,bg=#fdf6e3,bold] {index}:{name} "
              tab_separator "#[bg=#eee8d5] "

              command_ssh_prefix_command "sh -c 'test -n \"$SSH_CONNECTION\" && printf \"${config.home.username}@${host}:\"'"
              command_ssh_prefix_format "{stdout}"
              command_ssh_prefix_interval "0"
            }
          }

          children
        }
      }
    '';
  };
}
