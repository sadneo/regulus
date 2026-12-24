{ pkgs, ... }:

{
  nix = {
    package = pkgs.nix;
    settings.trusted-users = [ "aidan" ];
    extraOptions = ''
      experimental-features = nix-command flakes
    '';
  };

  programs.nh = {
    enable = true;
    flake = "/etc/nixos";
    clean.enable = true;
    clean.extraArgs = "--keep-since 4d --keep 3";
  };
  environment.sessionVariables.NH_OS_FLAKE = "/etc/nixos";
  environment.sessionVariables.NH_HOME_FLAKE = "/etc/nixos";

  # Run unpatched binaries (language servers, downloaded tooling).
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    zlib
    openssl
    icu
    glib
  ];
}
