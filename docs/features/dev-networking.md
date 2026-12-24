# Waka → Babel development networking

After switching Waka's Home Manager generation, fully quit and reopen
LibreWolf once so it loads the packaged policy. No profile migration is needed.

```sh
systemctl --user start dev-mode.target
systemctl --user stop dev-mode.target
journalctl --user -u dev-socks.service -b
```

Use `http://<project>.dev.localhost:<port>` with the actual Babel listener
port. `127.0.0.1` on Linux ephemeral ports (32768–60999) also goes to Babel,
so random-port dev stacks and their OAuth callbacks (e.g. local Supabase) work;
it falls back to Waka when the tunnel is off. While it is on, a Waka program's
own loopback login on those ports (`gh auth login` and the like) reaches Babel
instead: stop `dev-mode.target` for those. Bare `localhost` and other ports
still go to Waka. HTTPS uses normal certificate validation. Starting or stopping the
target does not touch interactive SSH or Zellij.

The embedded PAC and relaxed LibreWolf localhost proxy guard remain in
effect while the tunnel is off. Reserved URLs have no direct fallback when
the policy is loaded; keep Waka's `127.0.0.1:18180` reserved for this
tunnel. While running, local processes can use the SOCKS listener to reach
whatever destinations Babel's SSH server allows. The PAC is browser routing,
not an access-control rule.

To roll back, stop the target, switch back to the previous Home Manager
generation, then fully quit and reopen LibreWolf again.

## Regression checks

```sh
generation=$(nix build --no-link --print-out-paths .#homeConfigurations.aidan@waka.activationPackage)
DEV_NETWORKING_GENERATION="$generation" node --test src/home/features/dev-networking/test-dev-networking.mjs
```

After a LibreWolf upgrade, compare two loopback test servers on the same port
with different Waka and Babel responses: the reserved URL should show Babel
when on and an error when off, never Waka. Check that `localhost`, Syncthing
and public sites still work, and that restarting the target restores the
reserved URL without restarting LibreWolf.
