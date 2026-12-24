{
  config,
  lib,
  pkgs,
  ...
}:

lib.mkIf config.regulus.desktop.enable {
  environment.systemPackages = [ (pkgs.callPackage ./learnharness.nix { }) ];
}
