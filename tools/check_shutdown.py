"""Check managed shutdown with stdin open, as on a scheduled Windows host.
Run with python tools/check_shutdown.py PATH_TO_GODOT. Uses only a temporary world.
For a v0.2.0+ runner installation, pass the game executable and --exported.
"""
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import time


def run(root, restart, recovery=False, blocked=False):
    stop = root / "stop"
    log = root / ("restart.log" if restart else "first.log")
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    project = [] if "--exported" in sys.argv[2:] else ["--path", str(Path(__file__).resolve().parents[1])]
    args = [sys.argv[1], *project,
            "--headless", "--", "--server", "--no-update", "--mute",
            f"--test-port={port}", f"--save={root / 'world.sav'}", f"--stop-file={stop}"]
    with log.open("wb") as out, subprocess.Popen(
        args, stdin=subprocess.PIPE, stdout=out, stderr=subprocess.STDOUT,
        creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0)
    ) as game:
        try:
            if blocked:
                code = game.wait(timeout=120)
                output = log.read_text(errors="replace")
                if code != 1 or "Save blocked:" not in output or "Server ready" in output or "SCRIPT ERROR" in output:
                    raise RuntimeError(output[-1000:])
                print("PASS unsafe restore refused")
                return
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
            checks = {
                f"unexpected exit code {game.returncode}": game.returncode == 0,
                "stop file still present": not stop.exists(),
                "missing shutdown confirmation": "Saved. Stopping." in output,
                "world.dat missing": (root / "world.sav.d" / "world.dat").is_file(),
                "save did not reload": not restart or "Loaded the saved world" in output,
                "unexpected recovery state": recovery == ("Recovered saved world from" in output),
                "script error": "SCRIPT ERROR" not in output,
            }
            failed = [reason for reason, passed in checks.items() if not passed]
            if failed:
                raise RuntimeError(", ".join(failed) + "\n" + output[-1000:])
            print(f"PASS restart={restart} exit in {time.monotonic()-started:.2f}s")
        finally:
            if game.poll() is None:
                game.kill()
                game.wait()


if __name__ == "__main__":
    if "--exported" in sys.argv[2:]:
        # Older exports ignore --test-port and try to bind the production port.
        version = Path(sys.argv[1]).with_name("version.txt").read_text().strip()
        if tuple(map(int, version.split("."))) < (0, 2, 0):
            raise SystemExit("Use an export supporting isolated test ports (v0.2.0+)")
    with tempfile.TemporaryDirectory(prefix="hollowmere-stop-") as folder:
        run(Path(folder), False)
        root = Path(folder)
        run(root, True)

        # A newer, corrupted backup must be skipped. Keep the original
        # damaged bytes and verify the replacement on another clean boot.
        backups = root / "world.sav.backups"
        newest = backups / "9999-broken"
        shutil.copytree(next(backups.iterdir()), newest)
        (newest / "animals.dat").write_bytes(b"bad")
        live = root / "world.sav.d"
        (live / "world.dat").write_bytes(b"bad")
        run(root, True, recovery=True)
        damaged = next(root.glob("world.sav.d.damaged-*"))
        assert (damaged / "world.dat").read_bytes() == b"bad"
        run(root, True)
        # A missing account in a snapshot must prevent rollback.
        (live / "animals.dat").write_bytes(b"bad")
        (live / "names-001.dat").write_bytes(b"new account")
        run(root, False, blocked=True)
        assert (live / "names-001.dat").read_bytes() == b"new account"
        assert (live / "animals.dat").read_bytes() == b"bad"
