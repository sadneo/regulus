{
  programs.tmux = {
    enable = true;
    terminal = "foot";
    shortcut = "j";
    baseIndex = 1;
    mouse = true;

    keyMode = "vi";

    extraConfig = ''
      # --- General Settings ---
      bind c new-window -c "#{pane_current_path}"
      set-option -sa terminal-overrides ",foot:Tc"
      set -s set-clipboard on
      set -sg escape-time 0

      bind L \
          rename-window -t 1 'code' \; \
          new-window -t 2 -n 'util' \; \
          new-window -t 3 -n 'agent' 'opencode' \; \
          select-window -t 1

      # --- Solarized Light Theme (Flexoki Logic) ---
      # Backgrounds: bg_1=#fdf6e3, bg_2=#eee8d5
      # Text: tx_1=#52676f, tx_2=#657b83
      # Accents: Red=#d70000, Green=#5f8700, Yellow=#af8700, Blue=#0087ff

      set -g status-style "bg=#fdf6e3,fg=#52676f"
      set -g status-justify "left"
      set -g status-left-length "100"
      set -g status-right-length "100"

      # Messages & Panes
      set -g message-style "fg=#52676f,bg=#eee8d5,align=centre"
      set -g pane-border-style "fg=#e9e2cb"
      set -g pane-active-border-style "fg=#0087ff"

      # Status Left: [Prefix Indicator] [Session]
      set -g status-left "#[fg=#fdf6e3]#{?client_prefix,#[bg=#d70000],#[bg=#5f8700]}  #S "

      # Status Right: [Branch Symbol] [Branch Name]
      set -g status-right "#[fg=#fdf6e3,bg=#af8700]  #(git -C #{pane_current_path} branch --show-current 2>/dev/null) "

      # Window Formats
      setw -g window-status-format "#[bg=#eee8d5,fg=#657b83] #I[#W] "
      setw -g window-status-current-format "#[bg=#fdf6e3,fg=#52676f,bold] #I[#W] "

      # Modes & Selection
      setw -g mode-style "fg=#fdf6e3,bg=#af8700,bold"
    '';
  };
}
