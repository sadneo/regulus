# Run: nix eval --impure --file checks/t3code.nix
let
  flake = builtins.getFlake (toString ../.);
  babel = flake.homeConfigurations."aidan@babel".config;
  waka = flake.homeConfigurations."aidan@waka".config;
  unstable = flake.inputs.nixpkgs-unstable.legacyPackages.x86_64-linux;
  expectedPackage = (unstable.t3code.override { enableCodex = false; }).outPath;
  hasT3Code = cfg: builtins.any (pkg: pkg.outPath == expectedPackage) cfg.home.packages;
  server = babel.systemd.user.services.t3code;
in
assert hasT3Code babel || throw "Babel is missing T3 Code from pinned unstable nixpkgs";
assert hasT3Code waka || throw "Waka is missing T3 Code from pinned unstable nixpkgs";
assert !(waka.systemd.user.services ? t3code) || throw "Waka must not run a T3 Code service";
assert
  server.Service.ExecStart == [ "${expectedPackage}/bin/t3 serve --host 100.123.48.6 --port 3773" ]
  || throw "Babel's T3 Code must listen only on its Tailscale address";
assert
  server.Service.Restart == "on-failure" && server.Unit.StartLimitIntervalSec == 0
  || throw "Babel's T3 Code must retry if Tailscale is not ready";
assert
  builtins.elem "default.target" server.Install.WantedBy
  || throw "Babel's T3 Code must start on login";
assert
  (server.Service.StandardOutput or null) == "null"
  || throw "T3 Code prints a startup pairing secret to stdout; do not journal it";
assert
  babel.xdg.mimeApps.defaultApplications."x-scheme-handler/vscode"
  == [ "t3-vscode-url-handler.desktop" ]
  || throw "Babel must open T3 Code's ssh-remote links to itself locally";
assert
  !(waka.xdg.mimeApps.defaultApplications ? "x-scheme-handler/vscode")
  || throw "Waka must keep the stock VS Code URL handler";
{
  inherit (unstable.t3code) version;
}
