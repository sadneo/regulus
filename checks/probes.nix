# Probes: run or inspect the pinned packages to confirm they still support
# what this configuration relies on. They catch upstream changes, not typos
# in this repo, and only rebuild when the packages they probe change.
{
  lib,
  pkgs,
  babel,
  homes,
  oses,
}:

let
  probe =
    name: inputs: script:
    pkgs.runCommand name { nativeBuildInputs = inputs; } ''
      export HOME=$TMPDIR
      fail() { echo "${name}: $*" >&2; failed=1; }
      failed=0
      ${script}
      [ "$failed" = 0 ] || exit 1
      touch $out
    '';
in
{
  # Every setting becomes a llama-server flag; upstream renames them
  # (--no-mmap became --load-mode).
  llama-cpp-flags =
    let
      cfg = babel.services.llama-cpp;
    in
    probe "llama-cpp-flags" [ ] ''
      help=$(${cfg.package}/bin/llama-server --help 2>&1 || true)
      for flag in ${lib.escapeShellArgs (map (k: "--${k}") (builtins.attrNames cfg.settings))}; do
        grep -qE -- "(^|[ ,])$flag([ ,=]|$)" <<<"$help" \
          || fail "llama-server no longer accepts $flag"
      done
    '';

  # Font families named in the configs exist in that machine's fonts.
  fonts =
    let
      families =
        h:
        let
          fromSpec = spec: map (s: builtins.head (lib.splitString ":" s)) (lib.splitString "," spec);
          bar = builtins.match ".*font_family='([^']+)'.*" h.programs.i3status-rust.bars.default.settings.icons_format;
        in
        lib.unique (
          fromSpec h.programs.foot.settings.main.font
          ++ fromSpec h.programs.fuzzel.settings.main.font
          ++ lib.optionals (bar != null) bar
        );
      perMachine = lib.mapAttrsToList (name: os: {
        inherit name;
        families = families homes.${name};
        fonts = os.fonts.packages;
      }) (lib.filterAttrs (_: os: os.regulus.desktop.enable) oses);
    in
    probe "fonts" [ pkgs.fontconfig ] (
      lib.concatMapStrings (m: ''
        find ${lib.escapeShellArgs m.fonts} -type f \( -name '*.ttf' -o -name '*.otf' -o -name '*.ttc' \) \
          -exec fc-scan --format '%{family}\n' {} + | tr , '\n' | sort -u > ${m.name}
        for family in ${lib.escapeShellArgs m.families}; do
          grep -qxF "$family" ${m.name} || fail "${m.name}: no installed font provides \"$family\""
        done
      '') perMachine
    );

  # i3status-rust rejects unknown blocks and icon sets at startup but keeps
  # running, so give it a few seconds and read stderr.
  i3status-rust = probe "i3status-rust" [ pkgs.coreutils ] (
    lib.concatMapStrings (
      name:
      let
        h = homes.${name};
      in
      ''
        timeout 3 ${h.programs.i3status-rust.package}/bin/i3status-rs \
          ${h.xdg.configFile."i3status-rust/config-default.toml".source} >/dev/null 2>${name}.err || true
        if grep -q 'Failed to deserialize\|NotInBlock' ${name}.err; then
          fail "${name}: $(grep -m1 'Failed to deserialize' ${name}.err)"
        fi
      ''
    ) (builtins.attrNames homes)
  );

  # The Obsidian and Godot wrappers replace the upstream .desktop file. There
  # must be exactly one launcher entry, and it must start the wrapper.
  desktop-wrappers =
    let
      apps = [
        {
          bin = "obsidian";
          flags = [ "--ozone-platform=x11" ];
        }
        {
          bin = "godot4-mono";
          flags = [
            "--single-window"
            "WLR_NO_HARDWARE_CURSORS"
          ];
        }
      ];
    in
    probe "desktop-wrappers" [ ] (
      lib.concatMapStrings (
        name:
        let
          path = homes.${name}.home.path;
        in
        lib.concatMapStrings (app: ''
          entries=$(grep -lE '^Exec=(.*/)?${app.bin}( |$)' ${path}/share/applications/*.desktop || true)
          count=$(printf '%s' "$entries" | grep -c . || true)
          if [ "$count" != 1 ]; then
            fail "${name}: expected one launcher entry for ${app.bin}, found $count: $entries"
          else
            exec=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "$entries" | head -1)
            [ -x "$exec" ] || fail "${name}: ${app.bin} entry runs $exec, which is not an executable path"
            for flag in ${lib.escapeShellArgs app.flags}; do
              grep -qF -- "$flag" "$exec" || fail "${name}: $exec does not pass $flag"
            done
            icon=$(sed -n 's/^Icon=//p' "$entries" | head -1)
            if [ -n "$icon" ] && [ ! -e "$icon" ] \
              && [ -z "$(find -L ${path}/share/icons ${path}/share/pixmaps -name "$icon.*" -print -quit 2>/dev/null)" ]; then
              fail "${name}: ${app.bin} icon $icon does not resolve"
            fi
          fi
        '') apps
      ) (builtins.attrNames homes)
    );

  # zellij parses keybinds and the default layout before starting; upstream
  # renames actions and layout nodes.
  zellij-config =
    let
      h = homes.babel;
      file = f: h.xdg.configFile."zellij/${f}".source;
    in
    probe "zellij-config" [ ] ''
      mkdir -p cfg/layouts
      cp ${file "config.kdl"} cfg/config.kdl
      cp ${file "layouts/default.kdl"} cfg/layouts/default.kdl
      ZELLIJ_CONFIG_DIR=$PWD/cfg ${h.programs.zellij.package}/bin/zellij setup --check > out 2>&1 \
        || fail "$(grep -m3 -i 'fail\|error' out)"
    '';
}
