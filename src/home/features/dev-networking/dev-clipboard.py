import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import signal
import subprocess
import sys
import time

MAX_BYTES = 16 * 1024 * 1024
KEEP_MINUTES = 24 * 60
PATH_PATTERN = r"/tmp/waka-dev-images-\d+/image\.[a-zA-Z0-9]{10}"
RECEIVE = r"""
set -eu
export PATH=/run/current-system/sw/bin:/usr/bin:/bin
umask 077
dir=/tmp/waka-dev-images-$(id -u)
mkdir -m 700 -- "$dir" 2>/dev/null || :
[ ! -L "$dir" ] && [ "$(stat -c '%u:%a' -- "$dir")" = "$(id -u):700" ] && [ -d "$dir" ]
find "$dir" -maxdepth 1 -type f -name 'image.*' -mmin "+$3" -delete
file=$(mktemp --suffix=.part "$dir/image.XXXXXXXXXX")
trap 'rm -f -- "$file"' EXIT
trap 'exit 1' HUP INT TERM
cat > "$file"
sum=$(sha256sum < "$file")
[ "${sum%% *}" = "$2" ]
final=${file%.part}$1
mv -T -- "$file" "$final"
printf '%s\n' "$final"
"""


def digest(data):
    return hashlib.sha256(data).hexdigest()


def extension(data):
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return ".png"
    if data.startswith(b"\xff\xd8\xff"):
        return ".jpg"
    if data.startswith((b"GIF87a", b"GIF89a")):
        return ".gif"
    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return ".webp"


def timed_out(*_):
    raise TimeoutError("Clipboard source timed out")


def read_image(source):
    previous = signal.signal(signal.SIGALRM, timed_out)
    signal.alarm(4)
    try:
        data = source.read(MAX_BYTES + 1)
        if len(data) <= MAX_BYTES and extension(data):
            return data
    finally:
        signal.alarm(0)
        signal.signal(signal.SIGALRM, previous)


def current_image():
    with subprocess.Popen(
        ["wl-paste", "--no-newline", "--type", "image"],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
    ) as paste:
        try:
            data = read_image(paste.stdout)
            if data and paste.wait(timeout=1) == 0:
                return data
        finally:
            if paste.poll() is None:
                paste.kill()


def path_from_output(output, suffix):
    if re.fullmatch(PATH_PATTERN + re.escape(suffix) + "\n", output):
        return output[:-1]


def upload(data, suffix):
    remote = shlex.join(["sh", "-c", RECEIVE, "sh", suffix, digest(data), str(KEEP_MINUTES)])
    result = subprocess.run(
        ["ssh", "-T", "-S", "none", "-oBatchMode=yes", "-oStrictHostKeyChecking=yes",
         "-oClearAllForwardings=yes", "-oConnectTimeout=5", "babel", remote],
        input=data, stdout=subprocess.PIPE, timeout=20, check=True,
    )
    return path_from_output(result.stdout.decode("ascii"), suffix)


def record(state, kind, source):
    ready = state / "ready"
    ready.unlink(missing_ok=True)
    initial = state / "initial"
    skip = initial.read_text() if initial.exists() else ""
    initial.unlink(missing_ok=True)
    if kind != "data":
        return
    data = read_image(source)
    if not data or digest(data) == skip:
        return
    # shortcut: wl-paste serializes events, so copies superseded during a slow
    # upload can be missed; use a dedicated Wayland event client if this matters.
    path = upload(data, extension(data))
    if not path:
        raise ValueError("Babel did not confirm a valid image path")
    pending = state / "pending"
    pending.write_text(f"{digest(data)}\n{path}\n")
    pending.replace(ready)


def ready_path(state, data):
    suffix = extension(data)
    if not suffix:
        return
    try:
        with (state / "ready").open() as ready:
            if time.time() - os.fstat(ready.fileno()).st_mtime >= (KEEP_MINUTES - 5) * 60:
                return
            if ready.readline() == digest(data) + "\n":
                return path_from_output(ready.read(), suffix)
    except FileNotFoundError:
        return


def focused_foot():
    tree = json.loads(subprocess.check_output(["swaymsg", "-r", "-t", "get_tree"], timeout=2))
    stack = [tree]
    while stack:
        node = stack.pop()
        if node.get("focused") and node.get("app_id") in {"foot", "footclient"}:
            return node["id"]
        stack.extend(node.get("nodes", []) + node.get("floating_nodes", []))


def watcher_active():
    return subprocess.run(
        ["systemctl", "--user", "is-active", "--quiet", "dev-clipboard-copy.service"],
        timeout=2,
    ).returncode == 0


def paste_path(state):
    # Outside state: the runtime directory is gone while dev mode is off.
    with state.with_name("dev-clipboard-paste.lock").open("w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return
        return locked_paste_path(state)


def locked_paste_path(state):
    focus = focused_foot()
    if focus is None:
        return
    if not watcher_active():
        return "Dev Mode clipboard is off"
    data = current_image()
    if not data:
        return "No supported image on the clipboard"
    path = ready_path(state, data)
    if not path:
        return "Current image has not arrived on Babel; try again or recopy it"
    if current_image() != data or ready_path(state, data) != path:
        return "Clipboard changed; try again"
    if not watcher_active() or focused_foot() != focus:
        return
    # A real paste (Shift+Insert) is bracketed, so OpenCode attaches the image; typed text is not.
    # Not --paste-once: another selection reader consumes it before foot does.
    subprocess.run(["wl-copy", "--primary", "--type", "text/plain;charset=utf-8"],
                   input=path.encode("ascii"), timeout=2, check=True)
    subprocess.run(["wtype", "-M", "shift", "-k", "Insert", "-m", "shift"], timeout=2, check=True)


def main():
    state = Path(os.environ["XDG_RUNTIME_DIR"]) / "dev-clipboard"
    action = sys.argv[1]
    try:
        if action == "watch":
            (state / "ready").unlink(missing_ok=True)
            (state / "initial").unlink(missing_ok=True)
            # wl-paste --watch reports the existing selection on startup, too.
            data = current_image()
            if data:
                (state / "initial").write_text(digest(data))
            os.execvp("wl-paste", ["wl-paste", "--type", "image", "--watch",
                                  os.environ["DEV_CLIPBOARD_COMMAND"], "record"])
        if action == "record":
            record(state, os.environ.get("CLIPBOARD_STATE"), sys.stdin.buffer)
        if action == "paste":
            message = paste_path(state)
            if message:
                subprocess.run(["notify-send", "Dev Clipboard", message], timeout=2)
    except (OSError, subprocess.SubprocessError, ValueError):
        if action == "watch":
            raise
        # Do not log clipboard data or the remote command.
        print("Dev Clipboard: transfer or paste failed", file=sys.stderr)
        if action == "paste":
            subprocess.run(["notify-send", "Dev Clipboard", "Could not paste image path"], timeout=2)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
