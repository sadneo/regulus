// Set DEV_NETWORKING_GENERATION to the built Waka Home Manager activationPackage.
import assert from "node:assert/strict";
import { readFileSync, realpathSync } from "node:fs";
import { dirname, resolve } from "node:path";
import test from "node:test";
import vm from "node:vm";

const generation = process.env.DEV_NETWORKING_GENERATION;
assert.ok(generation, "set DEV_NETWORKING_GENERATION to the built Waka activationPackage");
const browser = realpathSync(`${generation}/home-path/bin/librewolf`);
const { policies } = JSON.parse(readFileSync(resolve(dirname(browser),
  "../lib/librewolf/distribution/policies.json"), "utf8"));
const pac = policies.Preferences["network.proxy.autoconfig_url"].Value;
const prefix = "data:application/x-ns-proxy-autoconfig,";
assert.ok(pac.startsWith(prefix), "the packaged PAC is embedded");
const proxy = "SOCKS5 127.0.0.1:18180";
const context = vm.createContext({});
vm.runInContext(decodeURIComponent(pac.slice(prefix.length)), context);

test("reserved hosts use SOCKS with no DIRECT fallback", () => {
  for (const host of ["pbx.dev.localhost", "nested.cr2.dev.localhost", "PBX.Dev.LOCALHOST."]) {
    for (const [scheme, port] of [["http", 3000], ["https", 8443], ["ws", 5173]]) {
      assert.equal(context.FindProxyForURL(`${scheme}://${host}:${port}/`, host), proxy, host);
    }
  }
});

test("local, similar, and public hostnames remain direct", () => {
  for (const host of [
    "localhost", "127.0.0.1", "::1", "syncthing.localhost",
    "dev.localhost", "DEV.LOCALHOST.", "notdev.localhost", "pbx.notdev.localhost",
    "pbx.dev.localhost.example.com", "github.com",
  ]) {
    assert.equal(context.FindProxyForURL("http://unused/", host), "DIRECT", host);
  }
});

test("127.0.0.1 on ephemeral ports uses SOCKS, falling back to Waka", () => {
  for (const port of [32768, 34505, 54321, 60999]) {
    assert.equal(context.FindProxyForURL(`http://127.0.0.1:${port}/auth/v1/callback?code=x`, "127.0.0.1"),
      `${proxy}; DIRECT`, String(port));
  }
  for (const [url, host] of [["http://127.0.0.1:3000/", "127.0.0.1"], ["http://127.0.0.1:61000/", "127.0.0.1"],
    ["http://127.0.0.1/", "127.0.0.1"], ["http://localhost:34505/", "localhost"], ["https://127.0.0.2:34505/", "127.0.0.2"]]) {
    assert.equal(context.FindProxyForURL(url, host), "DIRECT", url);
  }
});

test("the rendered SSH unit binds the same loopback endpoint as the packaged PAC", () => {
  const unit = readFileSync(`${generation}/home-files/.config/systemd/user/dev-socks.service`, "utf8");
  const forward = unit.match(/^ExecStart=.* -D (\S+)/m)?.[1];
  assert.equal(forward, "127.0.0.1:18180");
  assert.equal(context.FindProxyForURL("http://pbx.dev.localhost:3000/", "pbx.dev.localhost"),
    `SOCKS5 ${forward}`);
});
