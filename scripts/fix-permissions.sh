#!/usr/bin/env bash
# Reset ownership and modes of the Regulus checkout to the expected state.
#
#   scripts/fix-permissions.sh --check   report drift, change nothing (exit 1 on drift)
#   scripts/fix-permissions.sh           fix drift (re-runs itself with sudo if needed)
#
# Expected state:
#   - everything (including .git and symlinks) is owned by $OWNER:$GROUP
#   - nothing is group- or world-writable
#   - working-tree directories are 755
#   - tracked files are 755 if git records them executable, otherwise 644
#   - untracked files are 644 unless already executable by the owner, then 755
#   - inside .git only ownership and "no group/other write" are enforced, so
#     hooks stay executable and objects stay read-only
#   - git's core.sharedRepository is unset (it makes git create group-writable
#     files, which is how the old chmod-etc-nixos.sh setup drifted)
#
# The checkout is the one containing this script, so it also works in worktrees.
set -euo pipefail

OWNER=aidan
GROUP=users
REPO=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)

check=false
case "${1:-}" in
--check) check=true ;;
"") ;;
*)
  echo "usage: $0 [--check]" >&2
  exit 2
  ;;
esac

if ! $check && [ "$(id -u)" -ne 0 ]; then
  exec sudo "$0" "$@"
fi

cd "$REPO"
drift=0

report() {
  drift=1
  printf '%s\n' "$*"
}

git() { command git -c safe.directory="$REPO" "$@"; }

if shared=$(git config --local --get core.sharedRepository); then
  if $check; then
    report "git: core.sharedRepository = $shared (expected unset)"
  else
    git config --local --unset core.sharedRepository
  fi
fi

# Ownership, everywhere.
while IFS= read -r -d '' path; do
  if $check; then
    report "owner: $path ($(stat -c '%U:%G' "$path"))"
  else
    chown -h "$OWNER:$GROUP" "$path"
  fi
done < <(find . \( ! -user "$OWNER" -o ! -group "$GROUP" \) -print0)

# No group/other write, everywhere (symlink modes are meaningless; skip them).
while IFS= read -r -d '' path; do
  if $check; then
    report "writable by group/other: $path ($(stat -c '%a' "$path"))"
  else
    chmod go-w "$path"
  fi
done < <(find . ! -type l -perm /022 -print0)

# Exact modes in the working tree (not .git).
declare -A gitmode
while IFS= read -r -d '' entry; do
  meta=${entry%%$'\t'*}
  gitmode[${entry#*$'\t'}]=${meta%% *}
done < <(git ls-files -s -z)

expect() {
  local path=$1 rel=${1#./}
  if [ -d "$path" ]; then
    echo 755
  elif [ -n "${gitmode[$rel]:-}" ]; then
    [ "${gitmode[$rel]}" = 100755 ] && echo 755 || echo 644
  else
    [ -x "$path" ] && echo 755 || echo 644
  fi
}

while IFS= read -r -d '' path; do
  want=$(expect "$path")
  have=$(stat -c '%a' "$path")
  [ "$have" = "$want" ] && continue
  if $check; then
    report "mode: $path ($have, expected $want)"
  else
    chmod "$want" "$path"
  fi
done < <(find . -path ./.git -prune -o \( -type d -o -type f \) -print0)

if $check; then
  [ "$drift" -eq 0 ] && echo "$REPO: permissions as expected"
  exit "$drift"
fi
echo "$REPO: permissions reset"
