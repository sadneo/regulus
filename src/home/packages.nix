{
  inputs,
  pkgs,
  pkgs-unstable,
  ...
}:

{
  home.packages = with pkgs; [
    inputs.host-dashboard.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Desktop applications
    chromium
    discord
    zoom-us
    (symlinkJoin {
      name = "obsidian-x11";
      paths = [
        # Obsidian's app:// request filter reads `details.frame.origin`, but
        # on nixpkgs' newer Electron (45) requests made by a Web Worker
        # arrive without a frame, which throws "Cannot read properties of
        # undefined (reading 'origin')" in the main process and leaves the
        # request hanging. One such request is app://obsidian.md/worker.js,
        # the Metadata Cache Worker, so the vault never finishes indexing.
        # Cancelling frameless requests breaks indexing the same way, so a
        # missing frame falls back to `initiatorOrigin`, which Chromium sets
        # (app://obsidian.md for Obsidian's own workers) and pages cannot
        # forge. Foreign origins are still cancelled.
        (obsidian.overrideAttrs (old: {
          preInstall = (old.preInstall or "") + ''
            asar extract resources/obsidian.asar obsidian-src
            substituteInPlace obsidian-src/main.js \
              --replace-fail "C=d.origin,T=!0;" "C=d?d.origin:i.initiatorOrigin,T=!0;"
            asar pack obsidian-src resources/obsidian.asar
          '';
        }))
      ];
      buildInputs = [ makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/obsidian --add-flags "--ozone-platform=x11"
        rm $out/share/applications/*.desktop
        cp ${obsidian}/share/applications/*.desktop $out/share/applications/
        chmod +w $out/share/applications/*.desktop
        sed -i "s|^Exec=.*|Exec=$out/bin/obsidian|g" $out/share/applications/*.desktop
      '';
    })

    # Productivity & learning
    libreoffice-qt
    stirling-pdf
    anki
    zeal

    # Creative & media
    gimp
    aseprite
    losslesscut-bin
    piper

    # Development applications
    pkgs-unstable.vscode
    gitg
    discordchatexporter-desktop
    android-studio
    (symlinkJoin {
      name = "godot-wrapped";
      paths = [ godot_4-mono ];
      buildInputs = [ makeWrapper ];
      postBuild = ''
        # 1. Wrap the binary
        wrapProgram $out/bin/godot4-mono \
          --add-flags "--single-window" \
          --set WLR_NO_HARDWARE_CURSORS "1"

        # 2. Fix the .desktop file
        # Remove the read-only symlink created by symlinkJoin
        rm $out/share/applications/*.desktop

        # Copy the actual file into our wrapper's directory
        cp ${godot_4-mono}/share/applications/*.desktop $out/share/applications/

        # Nix copies inherit read-only permissions; we must make it writable before sed can edit it
        chmod +w $out/share/applications/*.desktop

        # Overwrite the Exec line
        sed -i "s|^Exec=.*|Exec=$out/bin/godot4-mono|g" $out/share/applications/*.desktop
      '';
    })

    # Gaming & remote access
    prismlauncher
    moonlight-qt
    wlvncc
    gamescope-wsi

    # System utilities & appearance
    pavucontrol
    seahorse
    mission-center
    nemo
    qbittorrent

    # Development tools
    gh
    tmux
    cloc
    tree-sitter
    lua-language-server
    ruff
    nixfmt
    shfmt
    distrobox
    tectonic
    pkgs-unstable.opencode
    pkgs-unstable.claude-code
    pkgs-unstable.codex
    pkgs-unstable.python314Packages.huggingface-hub
    pkgs-unstable.chatgpt

    # CLI utilities
    jq
    fzf
    ffmpeg
    imagemagick
    mpv
    pkgs-unstable.yt-dlp
    wf-recorder
    alsa-utils
    playerctl
    croc
    speedtest-cli
    amdgpu_top
    btop-rocm
    fastfetch
    macchina
    pfetch-rs
  ];
}
