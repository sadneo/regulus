# Home Manager configuration shared by every machine.
#
# src/machines/<name>/home.nix imports this and enables optional features through
# `regulus.*` options.
{
  imports = [
    ./packages.nix
    ./desktop.nix
    ./dotfiles.nix
    ./librewolf.nix
    ./features
  ];

  home.username = "aidan";
  home.homeDirectory = "/home/aidan";
  home.stateVersion = "25.05";

  nixpkgs.config.allowUnfree = true;
}
