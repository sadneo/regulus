"""Run after Home Manager activation: python3 src/home/features/shell/test-zellij-lock.py"""

import fcntl
import os
import pty
import select
import struct
import subprocess
import termios
import time

session = f"lock-check-{os.getpid()}"
pid, fd = pty.fork()
if pid == 0:
    env = {k: v for k, v in os.environ.items() if not k.startswith("ZELLIJ")}
    env["TERM"] = "xterm-256color"
    os.execvpe("zellij", ["zellij", "-s", session], env)

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 120, 0, 0))


def drain(seconds=2):
    deadline = time.monotonic() + seconds
    output = b""
    while time.monotonic() < deadline:
        if select.select([fd], [], [], 0.1)[0]:
            output += os.read(fd, 65536)
    return output


def send(keys, seconds=2):
    os.write(fd, keys)
    return drain(seconds)


try:
    drain(3)
    assert b" L " in send(b"\x07"), "Ctrl+g did not show Locked"
    assert b" N " in send(b"\x07"), "Ctrl+g did not show Normal"
    command = (
        "nvim -u NONE "
        "-c 'nnoremap <M-h> :echo \"LOCK_H\"<CR>' "
        "-c 'nnoremap <M-l> :echo \"LOCK_L\"<CR>'\r"
    )
    assert b" L " in send(command.encode(), 5), "Neovim did not autolock"
    for key in (b"h", b"l"):
        send(b"\x1b" + key)
        screen = subprocess.check_output(
            ["zellij", "-s", session, "action", "dump-screen"], timeout=5
        )
        assert b"LOCK_" + key.upper() in screen, f"Alt+{key.decode()} did not reach Neovim"
    assert b" N " in send(b":qa!\r", 3), "Exiting Neovim did not unlock"
    print("PASS: Ctrl+g, Neovim autolock/unlock, and Alt+h/l passthrough")
finally:
    subprocess.run(["zellij", "kill-session", session], capture_output=True)
    subprocess.run(["zellij", "delete-session", session], capture_output=True)
    os.close(fd)
    os.waitpid(pid, 0)
