#!@fish@

if test "$argv[1]" = --discover
    # Zellij joins argv before the hook: original argument boundaries are lost.
    # ponytail: whitespace splitting matches Zellij; use argv-aware discovery if upstream adds it.
    set -l args (string split -n ' ' -- "$RESURRECT_COMMAND")
    test (count $args) -gt 0; or exit 1
    set -l program (path basename -- "$args[1]")
    switch $program
        case resurrect
            # Already wrapped: don't accumulate runners on subsequent saves.
            printf '%s\n' "$RESURRECT_COMMAND"
            exit
        case opencode
            set args[1] opencode
            if not string match -qr -- '^(-s|--session(=.*)?|-c|--continue)$' $args[2..-1]
                set -a args --continue
            end
        case nvim .nvim-wrapped
            set args env ZELLIJ_NVIM_RESURRECT=1 nvim
        case fish .fish-wrapped
            set args
    end
    set -l command (string join ' ' -- (string escape -- $args))
    # A sentinel also gives plain shell panes a nonempty payload.
    set -l encoded (printf '%s' " $command" | @base64@ -w0)
    printf '%s %s\n' '@runner@' "$encoded"
    exit
end

set -l command (printf '%s' "$argv[1]" | @base64@ --decode)
if test $status -ne 0
    printf 'Invalid Zellij resurrection payload; opening Fish.\n' >&2
    exec @fish@ -i
end

# Load direnv after Fish configuration, but before launching the application.
# A blocked/broken .envrc leaves the interactive shell available for repair.
exec @fish@ -i -C "
    set -l environment (@direnv@ export fish)
    if test \$status -eq 0
        printf '%s\\n' \$environment | source
        $command
    else
        printf 'direnv failed; application not started. Fix the environment and retry.\\n' >&2
    end
"
