# Configuration every machine gets, with no toggles.
#
# Optional capabilities live in src/features/ behind `regulus.*.enable` options;
# src/machines/<name>/os.nix turns them on.
{
  imports = [
    ./nix.nix
    ./locale.nix
    ./environment.nix
    ./shell.nix
    ./users.nix
    ./boot.nix
    ./nhh.nix
    ./tripwires.nix
    ../features
  ];
}
