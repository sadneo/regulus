# LibreWolf and the rice

The rice is its own repository, [firefox-rice](https://github.com/sadneo/firefox-rice),
used here as a flake input. Its README covers the design, the `firefox-rice`
command and rollback.

| What | Where | Applied as |
|---|---|---|
| CSS, sidebar, keyboard and website fixes | firefox-rice, `chrome/` and `config/settings.json` | Link in the profile; locked prefs |
| Alt+1–4 clears, Sidebery shortcuts, active theme | firefox-rice, `config/settings.json` | `firefox-rice migrate`, by hand |
| Personal preferences (Sync, privacy, passwords, …) | `src/home/librewolf.nix` | Defaults; a value set in the browser wins |
| Profile directory name | `programs.firefox-rice.profile` in `src/machines/<name>/home.nix` | |
| Proxy policy (Waka) | `src/home/features/dev-networking/` | Locked policies |

## First switch on a machine

The profile holds a real `chrome/` directory from the old install script, and
Home Manager refuses to replace it.

1. Check that `programs.firefox-rice.profile` matches the `Path` in
   `~/.librewolf/profiles.ini`, and that Sidebery and Flexoki Light are
   installed.
2. Quit LibreWolf.
3. `mv ~/.librewolf/<profile>/chrome ~/.librewolf/<profile>/chrome.before-nix`
4. Switch to the new Home Manager generation.
5. Run `firefox-rice migrate --dry-run`, then `firefox-rice migrate`, then
   `firefox-rice status`.
6. Start LibreWolf. Check the look, that Alt+Shift+H outdents a Sidebery tab
   on a Wikipedia page, and on Waka the
   [dev networking](dev-networking.md#regression-checks) proxy.

## Updating the rice

Push the change in firefox-rice, then:

```sh
nix flake update firefox-rice
nix build --no-link .#checks.x86_64-linux.librewolf-{selectors,userchrome}
```

Quit LibreWolf, switch Home Manager, and run `firefox-rice status`. Run
`firefox-rice migrate` if it reports drift.

`librewolf-selectors` and `librewolf-userchrome` come from the rice but test
the LibreWolf this flake is about to install. How the rice renders is covered
by `nix build .#vm-test` in firefox-rice.
