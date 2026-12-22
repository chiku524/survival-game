"""Check managed shutdown with stdin open, as on a scheduled Windows host.
Run with python tools/check_shutdown.py PATH_TO_GODOT. Uses only a temporary world.
"""
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time


def run(root, restart):
    stop = root / "stop"
    log = root / ("restart.log" if restart else "first.log")
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    args = [sys.argv[1], "--path", str(Path(__file__).resolve().parents[1]),
            "--headless", "--", "--server", "--no-update", "--mute",
            f"--test-port={port}", f"--save={root / 'world.sav'}", f"--stop-file={stop}"]
    with log.open("wb") as out, subprocess.Popen(
        args, stdin=subprocess.PIPE, stdout=out, stderr=subprocess.STDOUT,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0)
    ) as game:
        try:
            deadline = time.monotonic() + 120
            while "Server ready on 127.0.0.1:" not in log.read_text(errors="replace"):
                if time.monotonic() > deadline or game.poll() is not None:
                    raise RuntimeError(log.read_text(errors="replace")[-1000:])
                time.sleep(0.25)
            started = time.monotonic()
            stop.touch()
            try:
                game.wait(timeout=15)
            except subprocess.TimeoutExpired:
                raise RuntimeError("Shutdown timed out. " + log.read_text(errors="replace")[-500:]) from None
            output = log.read_text(errors="replace")
            if (game.returncode or stop.exists() or "Saved. Stopping." not in output
                    or not (root / "world.sav.d" / "world.dat").is_file()
                    or (restart and "Loaded the saved world" not in output)
                    or "SCRIPT ERROR" in output):
                raise RuntimeError(output[-1000:])
            print(f"PASS restart={restart} exit in {time.monotonic()-started:.2f}s")
        finally:
            if game.poll() is None:
                game.kill()
                game.wait()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="hollowmere-stop-") as folder:
        run(Path(folder), False)
        run(Path(folder), True)
