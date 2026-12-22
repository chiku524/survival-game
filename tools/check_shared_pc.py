"""Run a private dedicated server with 99 bots and a D3D12 client on Windows."""
from pathlib import Path
import re
import socket
import subprocess
import sys
import tempfile
import time

project = Path(__file__).resolve().parents[1]


def run(root):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    stop = root / "stop"
    children = {}

    def start(name, *args):
        graphics = ["--rendering-driver", "d3d12"] if name == "player" else ["--headless"]
        cmd = [engine, "--path", str(project), "--audio-driver", "Dummy",
               *graphics, "--", "--mute", "--no-update", f"--test-port={port}", *args]
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = subprocess.SW_HIDE
        with (root / name).open("wb") as log:
            children[name] = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=log,
                                              stderr=subprocess.STDOUT,
                                              startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW)

    def read(name):
        return (root / name).read_text(errors="replace")

    def wait(name, token, seconds=120):
        end = time.monotonic() + seconds
        while token not in read(name):
            if "SCRIPT ERROR" in read(name) or time.monotonic() > end or any(p.poll() is not None for p in children.values()):
                raise RuntimeError({n: read(n)[-600:] for n in children})
            time.sleep(0.2)

    try:
        start("host", "--server", "--stats", f"--save={root / 'world.sav'}", f"--stop-file={stop}")
        wait("host", "Server ready on 127.0.0.1:")
        print(read("host")[-360:], flush=True)
        opts = ["--join=127.0.0.1", "--password=stand-in-pass"]
        start("bots", *opts, "--crowd=99", "--crowd-assigned")
        wait("bots", "joined=99 of 99")
        wait("host", "STATS players=99 ")
        before_load = read("host").count("FRAMES p99_us=")
        start("player", *opts, "--name=Benchmark", "--profile=shared-pc-test", "--active-test")
        wait("player", "TEST client ready", 145)
        # Include the partial five-second sample spanning client readiness.
        after_load = read("host").count("FRAMES p99_us=") + 1
        wait("host", "STATS players=100 ", 20)
        wait("player", "TEST active metres=", 60)
        wait("player", "TEST settled metres=", 60)
        print(read("player")[-700:], flush=True)
        for phase in ("active", "settled"):
            active = re.search(rf"TEST {phase} metres=(\d+) swings=(\d+)", read("player"))
            if not active or int(active[1]) < 10 or int(active[2]) < 8:
                raise RuntimeError(read("player")[-600:])
        lines = [s for s in read("host").splitlines() if s.startswith(("BOOT", "FRAMES", "JOIN", "STATS"))]
        peaks = [int(value) for value in re.findall(r"FRAMES p99_us=\d+ max_us=(\d+)", read("host"))]
        print("Host max_us in intervals overlapping client launch:", peaks[before_load:after_load])
        for line in lines:
            print(line.split("; animals")[0])
        samples = [s for s in lines if s.startswith("STATS ")]
        if ("D3D12" not in read("player") or any(p.poll() is not None for p in children.values())
                or sum(s.startswith("STATS players=100 ") for s in samples[-3:]) != 3
                or any("SCRIPT ERROR" in read(n) for n in children)):
            raise RuntimeError({n: read(n)[-600:] for n in children})
    finally:
        for name in ("player", "bots", "host"):
            proc = children.get(name)
            if proc and proc.poll() is None:
                if name == "host":
                    stop.touch()
                    try:
                        proc.wait(timeout=20)
                    except subprocess.TimeoutExpired:
                        pass
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()


if __name__ == "__main__":
    if sys.platform != "win32" or len(sys.argv) != 2:
        sys.exit("On Windows run python tools/check_shared_pc.py PATH_TO_GODOT.exe")
    engine = sys.argv[1].replace("_console.exe", ".exe")
    with tempfile.TemporaryDirectory(prefix="hollowmere-shared-") as folder:
        run(Path(folder))
