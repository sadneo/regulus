"""Run with: python3 src/home/features/shell/test-zellij-resurrect.py"""

import base64
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

source = Path(__file__).with_name("zellij-resurrect.fish").read_text()
fish, direnv = shutil.which("fish"), shutil.which("direnv")
assert fish and direnv

with tempfile.TemporaryDirectory(prefix="resurrect-", dir="/tmp/opencode") as tmp:
    root = Path(tmp)
    runner = root / "resurrect"
    for key, value in {
        "fish": fish, "direnv": direnv,
        "base64": shutil.which("base64"), "runner": str(runner),
    }.items():
        source = source.replace(f"@{key}@", value)
    runner.write_text(source)
    runner.chmod(0o755)
    subprocess.run([fish, "-n", str(runner)], check=True)
    env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=tmp, TERM="xterm")
    for key in list(env):
        if key.startswith("DIRENV_"):
            del env[key]
    for program in ("opencode", "nvim"):
        app = root / program
        app.write_text(
            f"#!{shutil.which('sh')}\n"
            f"printf 'APP:{program}:%s:%s\\n' \"$RESURRECT_TEST_ENV\" \"$ZELLIJ_NVIM_RESURRECT\"\n"
            "pnpm --version\n"
            "printf 'ARG:%s\\n' \"$@\"\n"
        )
        app.chmod(0o755)
    pnpm = root / "pnpm"
    pnpm.write_text(f"#!{shutil.which('sh')}\nprintf 'PNPM:available\\n'\n")
    pnpm.chmod(0o755)
    (root / ".envrc").write_text(f"export RESURRECT_TEST_ENV=loaded\nPATH_add {tmp}\n")

    def discover(command):
        result = subprocess.run(
            [fish, str(runner), "--discover"], env=dict(env, RESURRECT_COMMAND=command),
            text=True, capture_output=True, check=True,
        ).stdout.strip()
        executable, payload = result.split()
        assert executable == str(runner)
        return payload, base64.b64decode(payload).decode()

    payload, command = discover("/home/aidan/.nix-profile/bin/opencode")
    assert command.strip() == "opencode --continue", command
    for flags in ("--session ses_test", "-s ses_test", "--session=ses_test", "--continue", "-c"):
        _, command = discover(f"opencode {flags}")
        assert command.strip() == f"opencode {flags}", command
    _, command = discover("/nix/store/example/bin/nvim --cmd lua provider=0 file.txt")
    assert command.strip() == "env ZELLIJ_NVIM_RESURRECT=1 nvim", command
    _, command = discover("fish -i -C old-command")
    assert not command.strip(), command
    _, command = discover("printf opencode nvim")
    assert command.strip() == "printf opencode nvim", command
    wrapped = f"{runner} {payload}"
    result = subprocess.run(
        [fish, str(runner), "--discover"], env=dict(env, RESURRECT_COMMAND=wrapped),
        text=True, capture_output=True, check=True,
    )
    assert result.stdout.strip() == wrapped

    def restore(command):
        payload, _ = discover(command)
        result = subprocess.run(
            [fish, str(runner), payload], cwd=tmp, env=env,
            input="printf 'SHELL:%s\\n' $RESURRECT_TEST_ENV; exit\n",
            text=True, capture_output=True, timeout=20,
        )
        assert result.returncode == 0, result.stderr
        return result.stdout, result.stderr

    # Blocked direnv must leave a shell without starting the app.
    stdout, stderr = restore("opencode")
    assert "APP:" not in stdout and "direnv failed" in stderr, (stdout, stderr)
    assert "SHELL:" in stdout, stdout
    subprocess.run([direnv, "allow", tmp], cwd=tmp, env=env, check=True)
    for command in ("opencode", "nvim", "fish", "printf GENERIC"):
        stdout, stderr = restore(command)
        assert "SHELL:loaded" in stdout, (stdout, stderr)
        if command in ("opencode", "nvim"):
            assert f"APP:{command}:loaded:" in stdout, stdout
            assert "PNPM:available" in stdout, stdout
        if command == "opencode":
            assert "ARG:--continue" in stdout, stdout
        if command == "nvim":
            assert "APP:nvim:loaded:1" in stdout, stdout
    stdout, _ = restore("opencode literal;touch marker")
    assert "ARG:literal;touch" in stdout and not (root / "marker").exists(), stdout
    stdout, _ = restore("opencode --session ses_test")
    assert "ARG:--session" in stdout and "ARG:ses_test" in stdout and "ARG:--continue" not in stdout

    # Exercise the actual persistence plugin, with isolated sessions and a fast timer.
    nvim_config = Path(os.environ["HOME"]) / ".config/nvim"
    persistence_path = Path(os.environ["HOME"]) / ".local/share/nvim/lazy/persistence.nvim"
    lua = root / "check.lua"
    lua.write_text(r'''
local root, config, plugin = unpack(arg)
assert(loadfile(config .. "/init.lua"))
vim.opt.rtp:append(plugin)
local spec
for _, candidate in ipairs(dofile(config .. "/lua/plugins/util.lua")) do
    if candidate[1] == "folke/persistence.nvim" then spec = candidate end
end
assert(spec and spec.event == "VimEnter")
local timer_start = vim.fn.timer_start
vim.fn.timer_start = function(delay, callback, opts)
    assert(delay == 30000 and opts["repeat"] == -1)
    return timer_start(10, callback, opts)
end
local opts = { dir = root .. "/sessions/", branch = false, need = 1 }
local file = root .. "/buffer.txt"
vim.fn.writefile({ "one", "two", "three" }, file)
vim.g.zellij_resurrect = false
spec.config(nil, opts)
vim.cmd.edit(file)
vim.api.nvim_win_set_cursor(0, { 2, 0 })
local persistence = require("persistence")
assert(vim.wait(5000, function() return vim.fn.filereadable(persistence.current()) == 1 end))
vim.fn.timer_stopall()
persistence.stop()
vim.cmd("%bwipeout!")
vim.g.zellij_resurrect = true
spec.config(nil, opts)
assert(vim.api.nvim_buf_get_name(0) == file, "resurrection did not restore the buffer")
assert(vim.api.nvim_win_get_cursor(0)[1] == 2, "cursor was not restored")
local starter = dofile(config .. "/lua/plugins/ui.lua")[1]
assert(not starter.cond(), "starter obscures restored sessions")
vim.fn.timer_stopall()
persistence.stop()
vim.cmd("%bwipeout!")
vim.g.zellij_resurrect = false
assert(starter.cond(), "ordinary startup should keep the starter")
spec.config(nil, opts)
assert(vim.api.nvim_buf_get_name(0) == "", "ordinary startup unexpectedly restored a session")
vim.fn.timer_stopall()
persistence.stop()
vim.cmd("qa!")
''')
    subprocess.run(
        [shutil.which("nvim"), "--headless", "-u", "NONE", "-l", str(lua),
         tmp, str(nvim_config), str(persistence_path)],
        cwd=tmp, check=True, timeout=20,
    )

print("Resurrection checks passed: normalization, repeat saves, direnv, shell fallback, literal arguments, Neovim checkpoints/restoration.")
