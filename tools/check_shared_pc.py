"""Run a private dedicated server with 99 bots and a D3D12 client on Windows."""
import argparse
import ctypes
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


def observe_gpu(root, pid):
    """Read engine deltas out of process without pausing the game or log reader."""
    shell = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    script = r"""
    $ErrorActionPreference = 'SilentlyContinue'
    $memory = '\GPU Adapter Memory(*)\Dedicated Usage','\GPU Adapter Memory(*)\Shared Usage'
    $paths = @('\GPU Engine(*)\Utilization Percentage')
    if (Get-Counter -ListSet 'GPU Adapter Memory') { $paths += $memory }
    Get-Counter -Counter $paths -Continuous | ForEach-Object {
        $dedicated = 0
        $shared = 0
        $copy = 0.0
        $game = 0.0
        $other = 0.0
        $otherId = 0
        $found = $false
        foreach ($sample in $_.CounterSamples) {
            if ($sample.Path -like '*\dedicated usage') { $dedicated += $sample.CookedValue; continue }
            if ($sample.Path -like '*\shared usage') { $shared += $sample.CookedValue; continue }
            if ($sample.InstanceName -like '*_engtype_copy') {
                if ($sample.CookedValue -le 100) { $copy = [Math]::Max($copy, $sample.CookedValue) }
                continue
            }
            if ($sample.InstanceName -notmatch '^pid_(\d+)_.*_engtype_3d$') { continue }
            $value = $sample.CookedValue
            if ($value -lt 0 -or $value -gt 100) { continue }
            $owner = [int]$Matches[1]
            if ($owner -eq GAME_PID) {
                $found = $true
                $game = [Math]::Max($game, $value)
            } elseif ($value -gt $other) {
                $other = $value
                $otherId = $owner
            }
        }
        if ($found) {
            $ms = ([DateTimeOffset]$_.Timestamp).ToUnixTimeMilliseconds()
            "$ms $([int]$game) $([int]$other) $otherId $([int]($dedicated/1MB)) $([int]($shared/1MB)) $([int]$copy)"
        }
    }
    """
    try:
        with (root / "gpu").open("wb") as log:
            return subprocess.Popen([str(shell), "-NoProfile", "-NonInteractive", "-Command",
                                     script.replace("GAME_PID", str(pid))], stdout=log,
                                    stderr=subprocess.DEVNULL, creationflags=subprocess.CREATE_NO_WINDOW)
    except OSError:
        return None


def gpu_summary(log, worst):
    samples = [tuple(map(int, row)) for row in re.findall(r"^(\d+) (\d+) (\d+) (\d+) (\d+) (\d+) (\d+)\s*$", log, re.M)]
    end = re.search(r"end_ms=(\d+)", worst[1])
    if not samples or not end:
        print("Per-process GPU samples unavailable")
        return
    stop = int(end[1])
    start = stop - int(worst[0])
    # Counters cover roughly the preceding second. Do not infer that
    # independent engine maxima can be added or prove causality.
    overlap = [(t-stop, game, other, pid) for t, game, other, pid, *_ in samples
               if start <= t <= stop + 1000]
    print("GPU 3D samples:", len(samples), "mean game / busiest other %",
          *(round(sum(row[i] for row in samples)/len(samples), 1) for i in (1, 2)))
    print("Worst frame samples (ms from end, game %, busiest other %, PID):", overlap or "none")
    memory = [(t-stop, dedicated, shared, copy) for t, _, _, _, dedicated, shared, copy in samples
              if start-2000 <= t <= stop+2000 and dedicated]
    print("Adapter samples (ms from end, dedicated MiB, shared MiB, busiest copy %):", memory or "unavailable")
    if any(row[4] for row in samples):
        print("Peak adapter dedicated / shared MiB:", max(row[4] for row in samples), max(row[5] for row in samples))


def private_mib(proc):
    """Private commit, including paged-out allocations, from the child handle."""
    class Counters(ctypes.Structure):
        _fields_ = [("size", ctypes.c_uint32), ("faults", ctypes.c_uint32),
                    ("memory", ctypes.c_size_t * 8), ("private", ctypes.c_size_t)]

    counters = Counters()
    counters.size = ctypes.sizeof(counters)
    if not ctypes.windll.psapi.GetProcessMemoryInfo(
            ctypes.c_void_p(int(proc._handle)), ctypes.byref(counters), counters.size):
        raise ctypes.WinError()
    return round(counters.private / 1048576, 1)


def check_windows(log, expected):
    walks = re.findall(r"TEST (active|settled) metres=(\d+) swings=(\d+) frames=\d+ p99_ms=(\d+) max_ms=(\d+)", log)
    markers = re.findall(r"TEST interval (\d+)/(\d+) ", log)
    if len(walks) != expected or markers != [(str(i+1), str(expected)) for i in range(expected)]:
        raise RuntimeError("Missing or out-of-order interval")
    for i, (phase, metres, swings, _, _) in enumerate(walks):
        if phase != ("settled" if i else "active") or int(swings) < 8 or (i < 2 and int(metres) < 10):
            raise RuntimeError(f"Inactive client in interval {i+1}: {metres} metres, {swings} swings")
    # A single obstructed leg is normal in a long world traversal.
    for i in range(2, len(walks) - 2, 3):
        if sum(int(row[1]) for row in walks[i:i+3]) < 10:
            raise RuntimeError(f"Client stuck for a minute at interval {i+1}")
    return walks


def run(root):
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    stop = root / "stop"
    children = {}
    observer = None

    def start(name, *args):
        graphics = ["--rendering-driver", "d3d12"] if name == "player" else ["--headless"]
        if name == "player":
            args = (*args, f"--test-windows={windows}")
            if options.skip_warmup:
                args = (*args, "--test-skip-warmup")
        if name == "player" and options.reduced_gpu:
            args = (*args, "--test-reduced-gpu")
        elif name == "player" and options.uncapped:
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

    def clean_stop(name):
        if children[name].poll() is not None:
            raise RuntimeError(f"{name} exited before shutdown")
        stop.touch()
        if (children[name].wait(timeout=30) != 0 or stop.exists()
                or "Saved. Stopping." not in read(name) or "SCRIPT ERROR" in read(name)):
            raise RuntimeError(f"Unconfirmed shutdown of {name}: " + read(name)[-800:])

    host_args = ["--server", "--stats", f"--save={root / 'world.sav'}", f"--stop-file={stop}"]
    try:
        duel = ["--test-load-duel"] if options.combat else []
        start("host", *host_args, *duel)
        wait("host", "Server ready on 127.0.0.1:")
        print(read("host")[-360:], flush=True)
        opts = ["--join=127.0.0.1", "--password=stand-in-pass"]
        start("bots", *opts, "--crowd=99", "--crowd-assigned", *duel)
        wait("bots", "joined=99 of 99")
        wait("host", "STATS players=99 ")
        before_load = read("host").count("FRAMES p99_us=")
        start("player", *opts, "--name=Benchmark", "--profile=shared-pc-test", "--active-test")
        wait("player", "TEST client ready", 145)
        observer = observe_gpu(root, children["player"].pid)
        # Include the partial five-second sample spanning client readiness.
        after_load = read("host").count("FRAMES p99_us=") + 1
        wait("host", "STATS players=100 ", 20)
        if options.combat:
            wait("bots", "DUEL cooldown=", 30)
            for line in read("bots").splitlines():
                if line.startswith("DUEL "):
                    print(line, flush=True)
            if ("TEST duel ready players=100 physics_hz=30 strict=true" not in read("host")
                    or "DUEL cooldown=true block=true moving_miss=true ranged=true" not in read("bots")):
                raise RuntimeError("Combat under load failed: " + read("host")[-1200:])
        memory = []
        with (root / "player").open(errors="replace") as stream:
            for i in range(1, windows + 1):
                deadline = time.monotonic() + 60
                token = f"TEST interval {i}/{windows} "
                while True:
                    line = stream.readline()
                    if token in line:
                        break
                    if "TEST peer disconnected" in line:
                        # Preserve the unfinished sample before the isolated logs disappear.
                        time.sleep(0.3)
                        print("Interrupted interval:", i, read("player")[-900:], flush=True)
                        if observer is not None:
                            print("Recent GPU samples:", read("gpu").splitlines()[-15:], flush=True)
                        raise RuntimeError("Lost the active client before all windows completed")
                    if "SCRIPT ERROR" in line or time.monotonic() > deadline or any(
                            proc.poll() is not None for proc in children.values()):
                        raise RuntimeError({n: read(n)[-800:] for n in children})
                    if not line:
                        time.sleep(0.25)
                sample = {n: private_mib(p) for n, p in children.items()}
                memory.append(sample)
                if i <= 2 or i % 3 == 0:
                    print(line.strip(), "private MiB", sample, flush=True)
        print("Private MiB start / peak / end:", {
            n: (memory[0][n], max(m[n] for m in memory), memory[-1][n]) for n in children})
        # Include the server interval covering the end of the second walk.
        # The client stays connected until the next complete report.
        through_play = read("host").count("FRAMES p99_us=") + 1
        deadline = time.monotonic() + 15
        while read("host").count("PACING frames=") < through_play:
            if children["host"].poll() is not None or time.monotonic() >= deadline:
                raise RuntimeError(read("host")[-600:])
            time.sleep(0.2)
        player = read("player")
        print(player[:2400], flush=True)
        if ("TEST material warmup: drawn" in player) == options.skip_warmup:
            raise RuntimeError("Unexpected shader warm-up state")
        if player.count("TEST render cpu_ms=") != windows:
            raise RuntimeError("Missing rendering statistics for one or more intervals")
        expected = ("true fps_cap=60 scale=0.80" if options.reduced_gpu else
                    "false fps_cap=0 scale=1.00" if options.uncapped else
                    "false fps_cap=120 scale=1.00")
        if "TEST reduced_gpu=" + expected not in read("player"):
            raise RuntimeError("Unexpected client settings. Expected " + expected)
        if "reports while output was blocked" in read("host"):
            raise RuntimeError("Missing host reports due to blocked output")
        walks = check_windows(player, windows)
        counters = re.findall(r"^TEST interval .*? pipelines (.*)$", player, re.MULTILINE)
        if len(counters) != windows:
            raise RuntimeError("Missing pipeline measurements")
        totals = {}
        for row in counters:
            for key, count in re.findall(r"(\w+)=(\d+)", row):
                totals[key] = totals.get(key, 0) + int(count)
        print("Client pipeline compilations during play:", totals)
        print("Client total metres / swings:", sum(int(w[1]) for w in walks), sum(int(w[2]) for w in walks))
        print("Client worst p99 / maximum ms:", max(int(w[3]) for w in walks), max(int(w[4]) for w in walks))
        traces = re.findall(r"TEST (?:active|settled) [^\n]*max_ms=(\d+)\s+TEST budget [^\n]*\nTEST longest interval in ms: ([^\n]+)", player)
        if len(traces) != windows:
            raise RuntimeError("Missing client stall diagnostics")
        worst_client = max(traces, key=lambda pair: int(pair[0]))
        print("Worst client frame:", worst_client)
        draws = re.findall(r"max_draw_ms=(\d+) draw_end_ms=(\d+)", player)
        if len(draws) != windows:
            raise RuntimeError("Missing draw timing")
        duration, end = max(draws, key=lambda pair: int(pair[0]))
        print("Worst draw ms / end ms:", duration, end)
        if observer is not None:
            gpu_summary(read("gpu"), worst_client)
            if duration != "0" and f"end_ms={end}" not in worst_client[1]:
                print("GPU counters around longest draw:")
                gpu_summary(read("gpu"), (duration, f"end_ms={end}"))
        print("Client recovery frames:", re.findall(r"TEST pacing recovery_frames=(\d+)", player)[-1])
        ticks = re.findall(r"^TICK total_us=(\d+) (.*)$", read("host"), re.M)
        if not ticks:
            raise RuntimeError("Missing server tick breakdown")
        print("Peak server tick (us):", max(ticks, key=lambda pair: int(pair[0])))
        print("Host grid reuses:", sum(map(int, re.findall(r"grid_reuses=(\d+)", read("host")))))
        print("Windows above 25 ms p99:", sum(int(w[3]) > 25 for w in walks), "of", windows)
        frames = sum(int(n) for n in re.findall(r"^TEST (?:active|settled) .*? frames=(\d+)", player, re.M))
        budgets = re.findall(r"^TEST budget .*?over_25ms=(\d+) over_50ms=(\d+)", player, re.M)
        if len(budgets) != windows or not frames:
            raise RuntimeError("Missing client frame counts")
        print("Client frames above 25 / 50 ms:", sum(int(a) for a, _ in budgets),
              sum(int(b) for _, b in budgets), "of", frames)
        print("Draws at least 100 ms:", sum(map(int, re.findall(r"draws_at_least_100ms=(\d+)", player))))
        lines = [s for s in read("host").splitlines() if s.startswith(("BOOT", "FRAMES", "JOIN", "STATS", "LONGEST"))]
        peaks = [int(value) for value in re.findall(r"FRAMES p99_us=\d+ max_us=(\d+)", read("host"))]
        print("Host max_us in intervals overlapping client launch:", peaks[before_load:after_load])
        play_peaks = peaks[after_load - 1:through_play]
        print("Host max_us in intervals overlapping active play:", play_peaks if windows == 2 else max(play_peaks))
        reports = re.findall(r"PACING frames=(\d+) over_50ms=(\d+)", read("host"))
        rates = re.findall(r"^PACING .*physics_hz=(\d+)", read("host"), re.M)[after_load - 1:through_play]
        if not rates or any(rate != "30" for rate in rates):
            raise RuntimeError("Unexpected crowded server physics rate")
        print("Crowded server physics Hz:", rates[-1])
        active_windows = reports[after_load - 1:through_play]
        if len(active_windows) != through_play - after_load + 1 or player.count("TEST viewport gpu_ms_per_second=") != windows:
            raise RuntimeError("Missing pacing measurements")
        print("Host frames over 50 ms in intervals overlapping play:",
              sum(int(n) for _, n in active_windows), "of", sum(int(n) for n, _ in active_windows))
        # Keep the full trace for short runs. For longer tests preserve
        # the slowest interval and the final report without flooding stdout.
        if windows > 2:
            worst = after_load - 1 + play_peaks.index(max(play_peaks))
            longest = [line for line in lines if line.startswith("LONGEST ")]
            print("Worst host frame:", longest[worst])
            trace = longest[after_load - 1:through_play]
            steps = [int(re.search(r"steps=(\d+)", row)[1]) for row in trace]
            print("Windows with 8 physics steps in the worst frame:", steps.count(8), "of", len(steps))
        for line in (lines if windows == 2 else lines[-5:]):
            print(line.split("; animals")[0])
        updates = re.findall(r"joined=99 of 99 .*needs_min=(\d+)", read("bots"))
        # At 5 Hz even the last bot should get well over 50 updates per
        # 20 seconds. Check service to the least-served peer, not the mean.
        if (not updates or int(updates[-1]) < windows * 50
                or any(int(b) <= int(a) for a, b in zip(updates, updates[3:]))):
            raise RuntimeError(read("bots")[-600:])
        print("Minimum needs updates per stand-in:", updates[-1])
        samples = [s for s in lines if s.startswith("STATS ")]
        full = next((i for i, line in enumerate(samples) if line.startswith("STATS players=100 ")), len(samples))
        if any(not line.startswith("STATS players=100 ") for line in samples[full:]):
            raise RuntimeError("Host lost a peer during the session")
        if ("D3D12" not in player or any(p.poll() is not None for p in children.values())
                or sum(s.startswith("STATS players=100 ") for s in samples[-3:]) != 3
                or any(re.search("SCRIPT ERROR|SHADER ERROR|Shader compilation failed", read(n)) for n in children)):
            raise RuntimeError({n: read(n)[-600:] for n in children})
        if options.soak_minutes:
            # Save while all peers are present. Reopen the same isolated
            # world and verify that the entire population survived shutdown.
            clean_stop("host")
            for name in ("player", "bots"):
                if children[name].poll() is None:
                    children[name].kill()
                children[name].wait()
            children.clear()
            start("reload", *host_args)
            wait("reload", "Server ready on 127.0.0.1:")
            loaded = re.search(r"Loaded the saved world: day (\d+), \d+ buildings, (\d+) characters", read("reload"))
            if not loaded or int(loaded[2]) != 100:
                raise RuntimeError(read("reload")[-800:])
            clean_stop("reload")
            print("PASS managed restart:", loaded[0])
    finally:
        if observer is not None:
            if observer.poll() is None:
                observer.terminate()
            observer.wait()
        for name in ("player", "bots", "host", "reload"):
            proc = children.get(name)
            if proc and proc.poll() is None:
                if name in ("host", "reload"):
                    stop.touch()
                    try:
                        proc.wait(timeout=20)
                    except subprocess.TimeoutExpired:
                        pass
                if proc.poll() is None:
                    proc.kill()
                    proc.wait()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--reduced-gpu", action="store_true")
    modes.add_argument("--uncapped", action="store_true")
    parser.add_argument("--combat", action="store_true", help="verify two-peer melee and arrows during the 100-player test")
    parser.add_argument("--skip-warmup", action="store_true", help="compare without the offscreen draw")
    parser.add_argument("--soak-minutes", type=int, help="1 to 1440 minutes (default is two 20-second samples)")
    options = parser.parse_args()
    if sys.platform != "win32":
        parser.error("This D3D12 test requires Windows")
    if options.soak_minutes is not None and not 1 <= options.soak_minutes <= 1440:
        parser.error("--soak-minutes must be in 1..1440")
    windows = 3 * options.soak_minutes if options.soak_minutes else 2
    engine = options.godot.replace("_console.exe", ".exe")
    report_gpu_load()
    with tempfile.TemporaryDirectory(prefix="hollowmere-shared-") as folder:
        run(Path(folder))
