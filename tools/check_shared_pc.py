"""Run a private dedicated server with 99 bots and a D3D12 client on Windows."""
from pathlib import Path
import os
import re
import socket
import subprocess
import sys
import tempfile
import time

project = Path(__file__).resolve().parents[1]


def report_gpu_load():
    """Sample the busiest Windows GPU engine before any game process starts."""
    shell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    script = r"""
    $ErrorActionPreference = 'Stop'
    Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine |
        Where-Object { $_.UtilizationPercentage -gt 0 } |
        Sort-Object UtilizationPercentage -Descending | Select-Object -First 1 |
        ForEach-Object {
            if ($_.Name -match '^pid_(\d+)_.*_engtype_(\w+)$') {
                "pid=$($Matches[1]) engine=$($Matches[2]) usage=$($_.UtilizationPercentage)%"
            }
        }
    """
    try:
        sample = subprocess.run([str(shell), "-NoProfile", "-NonInteractive", "-Command", script],
                                capture_output=True, timeout=8, check=True)
    except (OSError, subprocess.SubprocessError):
        print("Pre-launch GPU counters unavailable", flush=True)
        return
    reading = sample.stdout.decode("ascii", "replace").strip()
    usage = re.search(r"usage=([0-9]+)%", reading)
    if reading and (not usage or int(usage[1]) > 100):
        print("Pre-launch GPU counter outside valid range", flush=True)
        return
    print("Pre-launch busiest GPU process:", reading or "no activity reported", flush=True)


def run(root):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    stop = root / "stop"
    children = {}

    def start(name, *args):
        graphics = ["--rendering-driver", "d3d12"] if name == "player" else ["--headless"]
        if name == "player" and "--reduced-gpu" in sys.argv:
            args = (*args, "--test-reduced-gpu")
        elif name == "player" and "--uncapped" in sys.argv:
            args = (*args, "--test-uncapped")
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
        # Include the server interval covering the end of the second walk.
        # The client stays connected until the next complete report.
        through_play = read("host").count("FRAMES p99_us=") + 1
        deadline = time.monotonic() + 15
        while read("host").count("PACING frames=") < through_play:
            if children["host"].poll() is not None or time.monotonic() >= deadline:
                raise RuntimeError(read("host")[-600:])
            time.sleep(0.2)
        print(read("player")[-2400:], flush=True)
        if read("player").count("TEST render cpu_ms=") != 2:
            raise RuntimeError("Missing rendering statistics for one or both intervals")
        expected = ("true fps_cap=60 scale=0.80" if "--reduced-gpu" in sys.argv else
                    "false fps_cap=0 scale=1.00" if "--uncapped" in sys.argv else
                    "false fps_cap=120 scale=1.00")
        if "TEST reduced_gpu=" + expected not in read("player"):
            raise RuntimeError("Unexpected client settings. Expected " + expected)
        for phase in ("active", "settled"):
            active = re.search(rf"TEST {phase} metres=(\d+) swings=(\d+)", read("player"))
            if not active or int(active[1]) < 10 or int(active[2]) < 8:
                raise RuntimeError(read("player")[-600:])
        lines = [s for s in read("host").splitlines() if s.startswith(("BOOT", "FRAMES", "JOIN", "STATS", "LONGEST"))]
        peaks = [int(value) for value in re.findall(r"FRAMES p99_us=\d+ max_us=(\d+)", read("host"))]
        print("Host max_us in intervals overlapping client launch:", peaks[before_load:after_load])
        print("Host max_us in intervals overlapping active play:", peaks[after_load - 1:through_play])
        windows = re.findall(r"PACING frames=(\d+) over_50ms=(\d+)", read("host"))
        active_windows = windows[after_load - 1:through_play]
        if not active_windows or read("player").count("TEST viewport gpu_ms_per_second=") != 2:
            raise RuntimeError("Missing pacing measurements")
        print("Host frames over 50 ms in intervals overlapping play:",
              sum(int(n) for _, n in active_windows), "of", sum(int(n) for n, _ in active_windows))
        for line in lines:
            print(line.split("; animals")[0])
        updates = re.findall(r"joined=99 of 99 .*needs_min=(\d+)", read("bots"))
        # At 5 Hz in a 40-second run even the last bot should get well
        # over 100 updates. Check the least-served peer, not the mean.
        if not updates or int(updates[-1]) < 100:
            raise RuntimeError(read("bots")[-600:])
        print("Minimum needs updates per stand-in:", updates[-1])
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
    if sys.platform != "win32" or len(sys.argv) < 2 or sys.argv[2:] not in ([], ["--reduced-gpu"], ["--uncapped"]):
        sys.exit("On Windows run python tools/check_shared_pc.py PATH_TO_GODOT.exe [--reduced-gpu | --uncapped]")
    engine = sys.argv[1].replace("_console.exe", ".exe")
    report_gpu_load()
    with tempfile.TemporaryDirectory(prefix="hollowmere-shared-") as folder:
        run(Path(folder))
