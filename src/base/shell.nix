# System-wide shell programs. Their user configuration (~/.config/fish, nvim,
# git) is managed by hand; see AGENTS.md.
{ lib, pkgs, ... }:

let
  inherit (pkgs) neovim-unwrapped;
in
{
  programs.nix-index = {
    enable = true;
    enableFishIntegration = true;
  };
  programs.fish.enable = true;
  # TODO: move most of this stuff to home-manager
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    # Tree-sitter compiles parsers from inside Neovim.
    package = pkgs.symlinkJoin {
      name = "${neovim-unwrapped.name}-with-compiler";
      inherit (neovim-unwrapped) meta version;
      passthru = { inherit (neovim-unwrapped) lua; };
      paths = [ neovim-unwrapped ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram "$out/bin/nvim" --suffix PATH : ${lib.makeBinPath [ pkgs.gcc ]}
      '';
    };
  };

  programs.git = {
    enable = true;
    config = {
      safe.directory = "/etc/nixos";
    };
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };
}
