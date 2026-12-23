#!/usr/bin/env python3
"""Runs every self-test and says pass or fail for each, on Linux or macOS.

    tools/test.py                  every test
    tools/test.py items war        only these
    tools/test.py --jobs 1         one at a time (the default is three at once)
    tools/test.py --keep           leave each game's output in the temp folder

This is the same runner as tools/test.ps1, for systems without PowerShell and
for CI. The list of tests and what each must print is read from test.ps1
itself, so there is one list to keep up to date.

Godot is looked for in $GODOT, then on the PATH as godot or godot4. Without a
screen (as on CI) run it under xvfb-run; tests take pictures, so they need a
window. The exit code is the number of tests that failed.
"""

import argparse
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PS1 = ROOT / "tools" / "test.ps1"


# --- Reading the list of tests out of test.ps1 -------------------------------

def _ps_string(text: str, i: int) -> tuple[str, int]:
    """A PowerShell string literal starting at text[i]; returns it and the index after."""
    quote = text[i]
    i += 1
    out = []
    while i < len(text):
        ch = text[i]
        if quote == "'":
            if ch == "'":
                if i + 1 < len(text) and text[i + 1] == "'":
                    out.append("'")
                    i += 2
                    continue
                return "".join(out), i + 1
            out.append(ch)
        else:
            if ch == "`" and i + 1 < len(text):
                nxt = text[i + 1]
                out.append({"n": "\n", "t": "\t", "0": "\0"}.get(nxt, nxt))
                i += 2
                continue
            if ch == '"':
                if i + 1 < len(text) and text[i + 1] == '"':
                    out.append('"')
                    i += 2
                    continue
                return "".join(out), i + 1
            out.append(ch)
        i += 1
    raise ValueError("unfinished string in test.ps1")


def _ps_value(text: str, i: int):
    while text[i].isspace():
        i += 1
    if text[i] in "'\"":
        return _ps_string(text, i)
    if text.startswith("@(", i):
        i += 2
        items = []
        while True:
            while text[i].isspace() or text[i] == ",":
                i += 1
            if text[i] == ")":
                return items, i + 1
            value, i = _ps_value(text, i)
            items.append(value)
    if text.startswith("$true", i):
        return True, i + 5
    if text.startswith("$false", i):
        return False, i + 6
    m = re.compile(r"-?\d+").match(text, i)
    if m:
        return int(m.group(0)), m.end()
    raise ValueError("cannot read test.ps1 at: " + text[i:i + 40])


def read_tests() -> list[dict]:
    text = PS1.read_text(encoding="utf-8")
    start = text.index("$tests = @(")
    tests = []
    for m in re.finditer(r"^\s*@\{ Name", text[start:], re.M):
        i = start + m.start()
        i = text.index("@{", i) + 2
        entry = {}
        while True:
            while text[i].isspace() or text[i] == ";":
                i += 1
            if text[i] == "}":
                break
            key = re.compile(r"\w+").match(text, i)
            i = text.index("=", key.end()) + 1
            value, i = _ps_value(text, i)
            entry[key.group(0)] = value
        for k in ("Expect", "Client", "Again"):
            if k in entry and isinstance(entry[k], str):
                entry[k] = [entry[k]]
        tests.append(entry)
    return tests


# --- Running them ------------------------------------------------------------

def find_godot() -> str | None:
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    for name in ("godot", "godot4"):
        found = shutil.which(name)
        if found:
            return found
    return None


class Run:
    def __init__(self, test: dict):
        self.test = test
        self.began = time.time()
        self.games: list[subprocess.Popen] = []
        self.helpers: list[subprocess.Popen] = []
        self.limit = 150
        self.second = False
        self.logs: list[Path] = []


def main() -> int:
    parser = argparse.ArgumentParser(description="Run the game's self-tests.")
    parser.add_argument("only", nargs="*", help="names of tests to run (default: all)")
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--keep", action="store_true")
    parser.add_argument("--limit-scale", type=float, default=float(os.environ.get("TEST_LIMIT_SCALE", "1")),
                        help="multiply each test's time limit, for slow machines such as CI")
    parser.add_argument("--shard", metavar="I/N", help="run group I of N (1-based, in registry order)")
    parser.add_argument("--render-on-demand", action="store_true",
                        help="draw only requested screenshots in simulation tests on software renderers")
    parser.add_argument("--list", action="store_true", help="print the test names and stop")
    args = parser.parse_args()

    tests = read_tests()
    if args.only:
        wanted = [w.strip() for part in args.only for w in part.split(",") if w.strip()]
        names = {t["Name"] for t in tests}
        unknown = [w for w in wanted if w not in names]
        if unknown:
            print("No such test: " + ", ".join(unknown))
            return 1
        tests = [t for t in tests if t["Name"] in wanted]

    if args.shard:
        if not re.fullmatch(r"[1-9]\d*/[1-9]\d*", args.shard):
            parser.error("expected --shard I/N")
        index, count = map(int, args.shard.split("/"))
        if index > count or count > len(tests):
            parser.error("expected 1 <= I <= N <= number of tests")
        tests = tests[index - 1::count]
    if args.list:
        print(" ".join(t["Name"] for t in tests))
        return 0

    godot = find_godot()
    if not godot:
        print("Godot was not found. Put it on the PATH as godot, or set GODOT to its path.")
        return 1

    work = Path(tempfile.mkdtemp(prefix="survival-tests-"))

    # Use loopback for pair tests even on a machine hosting a real world.
    def unused_port(kind: int) -> int:
        with socket.socket(socket.AF_INET, kind) as sock:
            sock.bind(("127.0.0.1", 0))
            return sock.getsockname()[1]

    test_port = unused_port(socket.SOCK_DGRAM)
    list_port = unused_port(socket.SOCK_STREAM)

    logs = {}

    def start_game(tag: str, game_args: list[str], headless: bool = False) -> subprocess.Popen:
        cmd = [godot, "--path", str(ROOT), "--audio-driver", "Dummy"]
        if os.environ.get("TEST_RENDERING_DRIVER"):
            cmd += ["--rendering-driver", os.environ["TEST_RENDERING_DRIVER"]]
        if headless:
            cmd.append("--headless")
        elif args.render_on_demand and any(a in ("--solo", "--host", "--join=127.0.0.1") for a in game_args):
            # Keep the real window, input, physics and wall clock. Drawing every
            # frame in software can cost seconds and desynchronize two peers.
            cmd.append("--disable-render-loop")
        cmd += ["--"] + game_args
        if tag.endswith(("-host", "-host2", "-client", "-list")) or "--test-accounts-again" in game_args:
            cmd.append(f"--test-port={test_port}")
        out = open(work / f"{tag}.out", "w")
        err = open(work / f"{tag}.err", "w")
        process = subprocess.Popen(cmd, stdout=out, stderr=err, stdin=subprocess.DEVNULL)
        logs[process.pid] = (Path(out.name), Path(err.name))
        return process

    def save(name: str) -> str:
        return f"--save={work / (name + '.sav')}"

    def start_test(test: dict) -> Run:
        name = test["Name"]
        run = Run(test)
        run.limit = int(test.get("Limit", run.limit))
        if test.get("Crowd"):
            run.helpers.append(start_game(f"{name}-host", ["--server", "--new-world", "--mute", "--stats", "--crowd-start", "--max-players=200", save(name)], True))
            time.sleep(6)
            run.games.append(start_game(f"{name}-client", ["--join=127.0.0.1", "--mute", f"--crowd={test['Crowd']}", "--crowd-seconds=22", "--password=stand-in-pass"], True))
        elif test.get("Worlds"):
            run.helpers.append(start_game(f"{name}-list", ["--list-server", f"--list-port={list_port}", "--mute", "--main-address=main.test:24565"], True))
            time.sleep(3)
            run.helpers.append(start_game(f"{name}-host", ["--server", "--new-world", "--mute", f"--list=http://127.0.0.1:{list_port}", "--world-name=Test World", "--war-hours=18.5-21", save(name)], True))
            time.sleep(6)
            run.games.append(start_game(f"{name}-client", ["--mute", f"--list=http://127.0.0.1:{list_port}", f"--test-{name}"], True))
        elif test.get("Accounts"):
            run.helpers.append(start_game(f"{name}-host", ["--server", "--new-world", "--mute", "--allow-test-requests", "--join-seconds=5", save(name)], True))
            time.sleep(6)
            run.games.append(start_game(f"{name}-client", ["--mute", f"--test-{name}", save(name)], True))
        elif test.get("Menu"):
            run.games.append(start_game(name, ["--mute", f"--test-{name}", save(name)]))
            run.limit = int(test.get("Limit", 40))
        elif test.get("Pair"):
            run.games.append(start_game(f"{name}-host", ["--host", "--new-world", "--mute", save(name), f"--test-{name}", f"--screenshot={work / (name + '-host.png')}"], headless=name == "pieces"))
            time.sleep(4)
            run.games.append(start_game(f"{name}-client", ["--join=127.0.0.1", "--profile=test-b", "--mute", f"--test-{name}", f"--screenshot={work / (name + '-client.png')}"], headless=name == "pieces"))
        elif test.get("Fixture"):
            src = ROOT / test["Fixture"].replace("\\", "/")
            if src.is_dir():
                shutil.copytree(src, work / f"{name}.sav")
            else:
                shutil.copy(src, work / f"{name}.sav")
            run.games.append(start_game(name, ["--solo", "--mute", save(name), f"--test-{name}"]))
        else:
            run.games.append(start_game(name, ["--solo", "--new-world", "--mute", save(name), f"--test-{name}", f"--screenshot={work / (name + '.png')}"]))
        run.logs = [log for process in run.games + run.helpers for log in logs[process.pid]]
        run.limit = int(run.limit * args.limit_scale)
        return run

    def start_again(run: Run) -> None:
        name = run.test["Name"]
        run.second = True
        if run.test.get("Accounts"):
            for helper in run.helpers:
                helper.kill()
            time.sleep(2)
            run.helpers = [start_game(f"{name}-host2", ["--server", "--mute", "--allow-test-requests", save(name)], True)]
            time.sleep(6)
            run.games = [start_game(f"{name}-again", ["--mute", "--test-accounts-again"], True)]
        else:
            run.games = [start_game(f"{name}-again", ["--solo", "--mute", save(name), f"--test-{name}-again"])]

        run.logs.extend(log for process in run.games + run.helpers for log in logs[process.pid])

    def problems_of(run: Run, timed_out: bool) -> list[str]:
        test = run.test
        problems = []
        if timed_out:
            problems.append(f"did not finish in {run.limit} seconds")
        tags = [test["Name"]]
        wants = [test.get("Expect", [])]
        if test.get("Pair"):
            tags = [f"{test['Name']}-host", f"{test['Name']}-client"]
            wants = [test.get("Expect", []), test.get("Client", [])]
        if test.get("Again"):
            tags.append(f"{test['Name']}-again")
            wants.append(test["Again"])
        for i, tag in enumerate(tags):
            side = ""
            if test.get("Pair"):
                side = ["host: ", "client: ", ""][i]
            if tag.endswith("-again"):
                side = "second run: "
            try:
                lines = (work / f"{tag}.out").read_text(errors="replace").splitlines()
            except OSError:
                lines = []
            for pattern in wants[i]:
                # PowerShell's -match ignores case; so does this.
                rx = re.compile(pattern, re.I)
                if not any(rx.search(line) for line in lines):
                    problems.append(f"{side}no line matching  {pattern}")
            # Godot prints script errors to stderr on Linux, and some to stdout.
            for stream in ("err", "out"):
                try:
                    text = (work / f"{tag}.{stream}").read_text(errors="replace").splitlines()
                except OSError:
                    text = []
                errors = [l for l in text if re.search(r"SCRIPT ERROR|Parse Error|Parser Error", l)]
                if tag == "crowd-client":
                    errors.extend(l for l in text if "ObjectDB instances" in l or "resources still in use at exit" in l)
                if tag == "pieces-client":
                    errors.extend(l for l in text if re.search(r"Node not found|Invalid packet received|process_simplify_path", l))
                if errors:
                    problems.append(f"{side}{errors[0].strip()}")
                    break
        return problems

    failed = passed = 0
    began = time.time()
    queue = list(tests)
    running: list[Run] = []
    print(f"Running {len(tests)} tests, up to {args.jobs} at once. This takes a few minutes.", flush=True)
    while queue or running:
        pair_running = any(r.test.get("Pair") for r in running)
        while queue and len(running) < args.jobs and not pair_running:
            if queue[0].get("Pair") and running:
                break
            nxt = start_test(queue.pop(0))
            running.append(nxt)
            if nxt.test.get("Pair"):
                pair_running = True
        time.sleep(0.5)
        still = []
        for run in running:
            alive = [g for g in run.games if g.poll() is None]
            late = time.time() - run.began > run.limit
            # Script exceptions can strand a coroutine and leave both peers
            # alive until timeout. Fail that case promptly and run the rest.
            fatal = next((line for path in run.logs
                          for line in path.read_text(errors="replace").splitlines()
                          if "SCRIPT ERROR:" in line), None)
            if alive and not late and not fatal:
                still.append(run)
                continue
            if not fatal and not late and run.test.get("Again") and not run.second:
                start_again(run)
                still.append(run)
                continue
            for game in alive + run.helpers:
                try:
                    game.kill()
                    game.wait(5)
                except Exception:
                    pass
            time.sleep(0.3)
            problems = problems_of(run, late)
            if fatal and not any(fatal.strip() in p for p in problems):
                problems.insert(0, fatal[:300])
            took = int(time.time() - run.began)
            if not problems:
                passed += 1
                print(f"PASS  {run.test['Name']:<9} {took:>3} s", flush=True)
            else:
                failed += 1
                print(f"FAIL  {run.test['Name']:<9} {took:>3} s", flush=True)
                for p in problems:
                    print(f"        {p}", flush=True)
                # What the games did say, so that a failure on a machine whose
                # files cannot be fetched (CI) can still be read from the log.
                if os.environ.get("TEST_SHOW_LINES"):
                    for out in sorted(work.glob(f"{run.test['Name']}*.out")):
                        said = [l for l in out.read_text(errors="replace").splitlines() if l.startswith(("TEST", "CROWD", "STATS"))]
                        for line in said[-12:]:
                            print(f"        {out.stem}: {line[:300]}", flush=True)
        running = still

    total = int(time.time() - began)
    print()
    if failed == 0:
        print(f"All {passed} tests passed in {total} seconds.")
    else:
        print(f"{failed} of {passed + failed} tests failed in {total} seconds. Each game's output is in {work}")
    if not args.keep and failed == 0:
        shutil.rmtree(work, ignore_errors=True)
    return failed


if __name__ == "__main__":
    sys.exit(main())
