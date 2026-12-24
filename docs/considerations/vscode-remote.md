# VS Code Remote-SSH to Babel

Babel's login shell is fish. Remote-SSH runs `ssh -T <host>` with no command,
writes its install script to stdin, and leaves stdin open. bash runs piped
input line by line, but fish reads stdin until EOF before running anything, so
the script never runs. `~/.vscode-server` is never created, and the client
fails with `Connecting with SSH timed out` right after `Authenticated ...
using "publickey"`. T3 Code's "Open in VS Code" button hits the same problem,
because it opens `aidan@babel.tail936b48.ts.net`. On Babel itself, that link
is opened locally by `t3-vscode-url-handler` (`src/home/features/t3code.nix`), so
no SSH happens there.

To reproduce on Babel:

```sh
(echo 'echo hi'; sleep 4) | fish -l   # prints after 4s
(echo 'echo hi'; sleep 4) | bash -l   # prints immediately
```

## Workaround (client side, on Waka)

Keep fish as the login shell. On the client, make VS Code's connections start
`bash -l` instead. In `~/.ssh/config` (manually managed, not in this repo):

```sshconfig
Host babel-code babel.tail936b48.ts.net
    HostName babel.tail936b48.ts.net
    User aidan
    RemoteCommand bash -l
```

In VS Code settings:

```json
"remote.SSH.enableRemoteCommand": true
```

The full Tailscale name is listed so that T3 Code's button works. `babel-code`
is for opening Remote-SSH by hand. Plain `ssh babel`, git, rsync, and the
`dev-socks` tunnel use other host names and are not affected.

Side effect: `ssh babel.tail936b48.ts.net <command>` fails, because ssh refuses
to use both a command and `RemoteCommand`. Use `babel` for anything that
passes a command.

## Other fish-login breakage

Most SSH tools pass a command string, which fish 4 parses fine, or start no
shell (`-N`, the sftp subsystem). These break:

- Remote dev tools that pipe a script over stdin, such as Remote-SSH,
  JetBrains Gateway, Zed remote, and Cursor.
- `ssh babel '<snippet>'` where the snippet uses bash-only syntax: `${VAR}`,
  `export X=...`, `for ... do ... done`, `[[ ]]`, here-docs, or `X=$(...)`.

If these pile up, the fuller fix is to make the login shell
`pkgs.bashInteractive` in `src/base/users.nix`, and have
`programs.bash.interactiveShellInit` `exec fish` (with `--login` when bash is a
login shell) for interactive sessions.
