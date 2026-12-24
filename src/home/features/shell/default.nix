# Terminal environment: foot, zellij, tmux, direnv. Fish itself is enabled
# system-wide (src/base/shell.nix) and configured by hand in ~/.config/fish.
{
  imports = [
    ./foot.nix
    ./zellij.nix
    ./tmux.nix
    ./direnv.nix
  ];
}
