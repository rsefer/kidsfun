#!/usr/bin/env python3

"""Waits for the hot-reload engine to report on a source file saved after it was last modified.

Usage: hotreload_wait.py FILE [--timeout SECONDS] [--events PATH]
       hotreload_wait.py --watching [--timeout SECONDS] [--events PATH]

Reads the JSON lines the injected shim appends to build/hotreload/events.jsonl (one per compile or load step).
Exit 0: the file was recompiled and reloaded. Exit 1: compilation failed (file:line errors are printed).
Exit 2: nothing happened before the timeout (a hint says why that usually is). With --watching, exit 0 once the
engine says it is watching for saves.
"""

import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

HINT = """No reload was reported for {name} within {timeout}s. Usual reasons:
  - The app isn't running under `make hotreload` (a normal install or Xcode run has no engine). Run `make hotreload`.
  - The change needs a rebuild: stored properties, enum cases, function signatures, generics, assets and other
    non-Swift resources only take effect after `make hotreload` rebuilds. Details: AGENTS.md, "Hot reload".
  - The file is outside this git worktree ({root}), which is all the engine watches.
  - The file isn't part of the app target, or was saved before the engine was watching (re-save it).
  - A reload is still compiling; re-run this command with a longer --timeout.
Events so far: {events}"""


def repo_root():
    here = Path(__file__).resolve().parent
    result = subprocess.run(["git", "rev-parse", "--show-toplevel"], cwd=here, capture_output=True, text=True)
    return Path(result.stdout.strip()) if result.returncode == 0 else here.parent


def read_events(path):
    events = []
    try:
        for line in path.read_text().splitlines():
            try:
                events.append(json.loads(line))
            except json.JSONDecodeError:
                continue  # a line still being written
    except FileNotFoundError:
        pass
    return events


def format_errors(event):
    lines = []
    for error in event.get("errors", []):
        lines.append(f"{error['file']}:{error['line']}:{error['column']}: error: {error['message']}")
    return lines or [f"{event.get('file', 'file')}: compilation failed (no error text was captured)"]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("file", nargs="?")
    parser.add_argument("--timeout", type=float, default=60)
    parser.add_argument("--events", type=Path)
    parser.add_argument("--watching", action="store_true")
    args = parser.parse_args()
    if not args.file and not args.watching:
        parser.error("give a FILE or --watching")

    root = repo_root()
    events_path = args.events or root / "build" / "hotreload" / "events.jsonl"

    if args.watching:
        since = 0.0
    else:
        source = Path(args.file).resolve()
        if not source.exists():
            sys.exit(f"{source} does not exist.")
        since = source.stat().st_mtime
    name = Path(args.file).name if args.file else "the engine"

    deadline = time.time() + args.timeout
    while time.time() < deadline:
        events = read_events(events_path)
        if args.watching:
            if any(event["event"] == "watching" for event in events):
                print("Hot reload engine is watching.")
                return 0
        else:
            recent = [event for event in events if event["ts"] >= since - 0.001]
            # A compile of any file shows up as compiling -> compiled -> reloaded, or compiling -> failed.
            for event in recent:
                if event["event"] == "failed" and event.get("file") == name:
                    print("\n".join(format_errors(event)))
                    return 1
            for event in recent:
                if event["event"] == "reloaded" and event.get("file") == name:
                    print(f"Reloaded {name} in {event['ms']} ms.")
                    for warning in (e["message"] for e in recent if e["event"] == "warning"):
                        print(f"warning: {warning}")
                    return 0
        time.sleep(0.1)

    summary = ", ".join(f"{event['event']}:{event.get('file', '')}" for event in read_events(events_path)[-6:]) or "none"
    print(HINT.format(name=name, timeout=int(args.timeout), root=root, events=summary), file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
