{ pkgs, ... }:

{
  services.tailscale = {
    enable = true;
    extraUpFlags = [ "--operator=aidan" ];
  };

  systemd.services.taildrop-mover = {
    description = "Automatically move taildrop files to /srv/taildrop";
    after = [ "tailscaled.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Restart = "always";
      User = "root";
    };
    script = ''
      set -euo pipefail
      SRC="/var/lib/tailscale/files"
      DST="/srv/taildrop"
      ${pkgs.inotify-tools}/bin/inotifywait -m -r -e create -e moved_to --format '%w %f' "$SRC" |\
      while read DIR FILE; do
        case "$FILE" in
          *.partial) continue ;;
        esac
        mv "$DIR$FILE" "$DST/"
        chown :taildrop "$DST/$FILE"
        chmod 660 "$DST/$FILE"
      done
    '';
  };
}
