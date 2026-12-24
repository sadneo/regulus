{ pkgs, ... }:

{
  environment.sessionVariables = {
    XDG_CACHE_HOME = "$HOME/.cache";
    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_DATA_HOME = "$HOME/.local/share";
    XDG_STATE_HOME = "$HOME/.local/state";

    # A list, so NixOS prepends it to its own PATH. A string with ":$PATH"
    # left a literal "$PATH" entry in every session's PATH.
    PATH = [
      "$HOME/.local/bin"
      "$HOME/.local/share/cargo/bin"
    ];

    # User environment for every session (sway, its units' children, SSH,
    # fish). These were in ~/.config/fish/conf.d/env.fish, which only fish
    # saw, and in home.sessionVariables, which nothing sources here because
    # Home Manager doesn't manage a shell.
    BROWSER = "librewolf";
    QT_QPA_PLATFORM = "wayland;xcb";
    MOZ_ENABLE_WAYLAND = "1";
    KITTY_ENABLE_WAYLAND = "1";
    ANKI_WAYLAND = "1";
    _JAVA_AWT_WM_NONREPARENTING = "1"; # Java GUIs render blank under sway without it
    CAPACITOR_ANDROID_STUDIO_PATH = "android-studio"; # Capacitor otherwise looks in /usr/local

    # Tool homes, kept out of $HOME.
    GOPATH = "$HOME/.go";
    QHOME = "$HOME/Projects/q";
    ANDROID_HOME = "$HOME/.local/share/android";
    CARGO_HOME = "$HOME/.local/share/cargo";
    RUSTUP_HOME = "$HOME/.local/share/rustup";
    OPAMROOT = "$HOME/.local/share/opam";
    PARALLEL_HOME = "$HOME/.config/parallel";
  };

  environment.systemPackages = with pkgs; [
    fd
    eza
    ripgrep
    busybox
    file
    zip
    git
  ];

  # Kill the heaviest user cgroup under sustained memory pressure instead of freezing.
  systemd.oomd.enableUserSlices = true;
}
