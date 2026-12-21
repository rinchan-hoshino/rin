#!/usr/bin/env python3
"""
edge-watch.py — Minimal zero-token edge-detection watcher (Python 3 stdlib only).

Compares the current snapshot of a local file or command output against a persisted
state file.
- If unchanged: exits 0 silently (0 tokens, no agent wakeup).
- If changed:   updates state atomically and prints one structured event JSON to stdout.
- With --once:  creates a `.disarmed` marker after the first transition so it never fires twice.

Usage examples:
  python3 edge-watch.py --id repo-head --command "git rev-parse HEAD" --state-dir ./state
  python3 edge-watch.py --id status-file --source-file ./status.txt --state-dir ./state --once
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Any


def utc_now_iso() -> str:
    return dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def read_source(source_file: str | None, command: str | None) -> str:
    if source_file:
        path = Path(source_file)
        if not path.exists():
            return ""
        return path.read_text(encoding="utf-8", errors="replace").strip()

    if command:
        proc = subprocess.run(
            command,
            shell=True,
            capture_output=True,
            text=True,
            timeout=30,
        )
        if proc.returncode != 0:
            raise RuntimeError(f"Command failed ({proc.returncode}): {proc.stderr.strip()}")
        return proc.stdout.strip()

    raise ValueError("Either --source-file or --command must be provided.")


def sha256_text(text: str) -> str:
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def atomic_write_json(path: Path, payload: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp, path)


def load_json(path: Path) -> dict[str, Any] | None:
    if not path.exists():
        return None
    return json.loads(path.read_text(encoding="utf-8"))


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Zero-token edge-detection watcher.")
    parser.add_argument("--id", required=True, help="Unique watcher ID (used for state filename).")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--source-file", help="Path to a local file to watch.")
    source.add_argument("--command", help="Shell command whose stdout is watched.")
    parser.add_argument("--state-dir", default="./state", help="Directory for persisted snapshots.")
    parser.add_argument("--event-type", default="edge.changed", help="Event type in emitted JSON.")
    parser.add_argument(
        "--once",
        action="store_true",
        help="Auto-disarm after emitting the first real state transition.",
    )
    parser.add_argument(
        "--emit-on-init",
        action="store_true",
        help="Emit an event on the very first run (default: establish baseline silently).",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    state_dir = Path(args.state_dir)
    state_path = state_dir / f"{args.id}.json"
    disarm_path = state_dir / f"{args.id}.disarmed"

    # If a once-trigger already fired, exit silently at 0 tokens.
    if args.once and disarm_path.exists():
        return 0

    current_value = read_source(args.source_file, args.command)
    current_hash = sha256_text(current_value)
    now = utc_now_iso()

    previous = load_json(state_path)
    if previous is None:
        atomic_write_json(
            state_path,
            {
                "id": args.id,
                "hash": current_hash,
                "value": current_value,
                "updated_at": now,
            },
        )
        if not args.emit_on_init:
            return 0
        prev_value = None
    else:
        if previous.get("hash") == current_hash:
            # Unchanged -> silent exit 0 (zero tokens).
            return 0
        prev_value = previous.get("value")
        atomic_write_json(
            state_path,
            {
                "id": args.id,
                "hash": current_hash,
                "value": current_value,
                "updated_at": now,
            },
        )

    event = {
        "schema_version": "1.0",
        "event_type": args.event_type,
        "watcher_id": args.id,
        "timestamp": now,
        "once": bool(args.once),
        "previous_value": prev_value,
        "current_value": current_value,
    }

    if args.once:
        disarm_path.parent.mkdir(parents=True, exist_ok=True)
        disarm_path.write_text(f"disarmed_at={now}\n", encoding="utf-8")

    # Emit one compact JSON line for downstream queue/agent invocation.
    print(json.dumps(event, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as exc:
        print(f"[edge-watch] error: {exc}", file=sys.stderr)
        sys.exit(1)
