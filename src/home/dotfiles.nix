{ config, lib, ... }:

let
  source = ../dotfiles;
  checkout = config.lib.file.mkOutOfStoreSymlink "/etc/nixos/src/dotfiles";

  # Discover files in the flake snapshot, then point the links at the checkout.
  linkFiles =
    directory: destination:
    let
      prefix = "${toString source}/${directory}/";
    in
    lib.listToAttrs (
      map (
        file:
        let
          relative = lib.removePrefix prefix (toString file);
        in
        lib.nameValuePair "${destination}${relative}" {
          source = "${checkout}/${directory}/${relative}";
        }
      ) (lib.filesystem.listFilesRecursive (source + "/${directory}"))
    );

  configDirectories = lib.filterAttrs (name: kind: kind == "directory" && name != "bin") (
    builtins.readDir source
  );
in
{
  xdg.configFile = lib.mergeAttrsList (
    lib.mapAttrsToList (directory: _: linkFiles directory "${directory}/") configDirectories
  );

  home.file = linkFiles "bin" ".local/bin/";
}
