#!/usr/bin/env bash
# Print the output path of every machine's OS and Home Manager configuration.
#
#   scripts/output-hashes.sh > before.txt
#   ...refactor...
#   scripts/output-hashes.sh | diff before.txt -
#
# Identical output proves a change was purely structural: nothing that would be
# built or activated differs. Specialisations are included in the OS toplevel.
set -euo pipefail
flake=${1:-.}
for machine in babel waka; do
  printf 'os/%s %s\n' "$machine" \
    "$(nix eval --raw "$flake#nixosConfigurations.$machine.config.system.build.toplevel.outPath")"
  printf 'home/%s %s\n' "$machine" \
    "$(nix eval --raw "$flake#homeConfigurations.\"aidan@$machine\".activationPackage.outPath")"
done
