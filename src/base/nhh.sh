# nhh: runtime helpers for this machine's NixOS generations.
#
#   nhh spec               show the active, default and alternate profiles
#   nhh spec <name>        switch to <name> live, then run hooks
#
# Hooks are declared in Nix with regulus.specialisation.hooks.{leave,enter}
# and stored in each generation at /etc/regulus/hooks/. After the switch,
# the old generation's leave hook runs, then the new generation's enter hook.
# Every command is echoed before it runs.

profile=/nix/var/nix/profiles/system

say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
run() {
  printf '+ %s\n' "$*"
  "$@"
}
die() {
  printf 'nhh: %s\n' "$*" >&2
  exit 1
}

usage() {
  local parent=$1
  local spec
  cat <<EOF
usage: nhh spec [<name>]

Default profile: $(profile_name "$parent")
Installed specialisations:
$(for spec in "$parent"/specialisation/*; do [[ -e $spec ]] && printf '  %s\n' "${spec##*/}"; done)
EOF
}

profile_name() {
  cat "$1/etc/networking-profile" 2>/dev/null || true
}

run_hook() { # <kind> <system path>
  local hook="$2/etc/regulus/hooks/$1"
  if [[ ! -x $hook ]]; then
    say "no $1 hook in $2"
    return 0
  fi
  say "$1 hook: $hook"
  sed 's/^/    | /' "$hook"
  # A failing hook is reported but does not undo the switch.
  local rc=0
  run "$hook" || rc=$?
  if [[ $rc -ne 0 ]]; then
    printf 'nhh: %s hook failed (exit %s); the switch itself succeeded\n' "$1" "$rc" >&2
    return 1
  fi
}

spec() {
  local parent
  parent=$(readlink -e "$profile") || die "cannot resolve $profile"

  if [[ $# -eq 0 ]]; then
    say "active: $(profile_name /run/current-system) ($(readlink -f /run/current-system))"
    usage "$parent"
    return 0
  fi
  [[ $# -eq 1 ]] || {
    usage "$parent" >&2
    exit 2
  }

  local name=$1
  case "$name" in
    ""|.|..|*/*) die "invalid profile name '$name'" ;;
  esac

  local target="$parent/specialisation/$name"
  if [[ $name == "$(profile_name "$parent")" ]]; then
    target=$parent
  fi
  [[ -x $target/bin/switch-to-configuration ]] || {
    usage "$parent" >&2
    die "no installed profile '$name' in $profile"
  }

  if [[ $EUID -ne 0 ]]; then
    say "re-running as root"
    run exec sudo "$0" spec "$name"
  fi

  local old new
  old=$(readlink -f /run/current-system)
  new=$(readlink -f "$target")

  say "from: $(profile_name "$old") ($old)"
  say "to:   $name ($new)"
  if [[ $old == "$new" ]]; then
    say "$name is already active; nothing to do"
    return 0
  fi

  say "activating $name"
  run "$new/bin/switch-to-configuration" switch || return "$?"

  local status=0
  run_hook leave "$old" || status=1
  run_hook enter "$new" || status=1

  say "active: $(profile_name /run/current-system)"
  return "$status"
}

case "${1:-}" in
spec)
  shift
  spec "$@"
  ;;
*)
  usage "$profile" >&2
  exit 2
  ;;
esac
