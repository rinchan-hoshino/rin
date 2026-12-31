# 03 · File-First Conditional Trigger Engine

## Problem

Autonomous agents rely on timers to monitor external systems, run routine maintenance, and wake up for deferred tasks. Traditional cron setups suffer from two major flaws in an LLM workspace:

1. **Opaque State & Poor Auditability**: Schedules hidden inside system crontabs or internal SQLite tables leave no readable diff when an agent creates, modifies, or cancels its own timers.
2. **Idle Token Waste**: Waking an LLM every 5 minutes to check whether a Git branch moved, a build broke, or an inbox received urgent mail burns millions of tokens across weeks when 98% of checks find nothing new.

Module 03 models every trigger as a plain **Git-tracked directory** (`jobs/<id>/`) and introduces a **stateful zero-token `check` gatekeeper protocol** over `stdin`/`stdout`.

---

## Architecture Overview

```mermaid
flowchart LR
    DIR["jobs/<id>/ (job.json + prompt.md)"] --> SCHED["Trigger Scheduler"]
    SCHED -->|"on tick: pipe {now, slot, state} via stdin"| CHK["Optional check Gatekeeper"]
    CHK -->|"ready: false + new state"| CUR["state/jobs/<id>.json (0 LLM tokens)"]
    CHK -->|"ready: true + state + payload"| ENQ["Assemble prompt + payload -> Queue (01)"]
    SCHED -->|"one-shot 'at' completed / retired"| TRASH["jobs/.trash/<id>-<ts>/"]
```

---

## 1. Directory-as-Trigger (`jobs/<id>/`)

Each trigger lives in its own directory under `jobs/<id>/` with two files:

```text
jobs/
├── repo-release-watch/
│   ├── job.json            # Declarative schedule and optional check gatekeeper
│   └── prompt.md           # Instructions delivered to the agent when fired
├── nightly-dreaming/
│   ├── job.json
│   └── prompt.md
├── self-wake/
│   ├── job.json            # One-shot 'at' timer managed by Autonomous Pulse (04)
│   └── prompt.md
└── .trash/                 # Archived one-shot or retired triggers
```

### Auditability & Lifecycle

- **Git Change Trail**: Because `jobs/` is plain text inside the workspace repository (while runtime cursors live separately under gitignored `state/jobs/`), an automated or periodic Git commit captures a complete audit history of when triggers were added, rescheduled, or retired.
- **Hot Reload**: The scheduler watches `jobs/` (via OS file events or lightweight directory mtime checks) and reloads modified `job.json` definitions without restarting the daemon.
- **Clean Archival (`.trash/`)**: Completed one-shot (`at`) triggers and retired jobs are moved atomically to `jobs/.trash/<id>-<YYYYMMDDTHHMMSSZ>/` rather than unlinked silently, preserving full forensic visibility of recently fired timers.

---

## 2. Declarative `job.json` Schema

A single uniform schema covers **calendar cron**, **fixed intervals**, and **one-shot self-archiving timestamps**:

### Mode A: Calendar `cron`

```json
{
  "id": "repo-release-watch",
  "enabled": true,
  "schedule": {
    "kind": "cron",
    "expr": "*/15 * * * *",
    "tz": "UTC"
  },
  "check": {
    "command": ["./scripts/edge-watch.sh", "--", "git", "ls-remote", "origin", "HEAD"],
    "timeout_sec": 15
  }
}
```

### Mode B: Fixed `interval`

```json
{
  "id": "service-health-gate",
  "enabled": true,
  "schedule": {
    "kind": "interval",
    "every": "5m"
  },
  "check": {
    "command": ["./scripts/check-health.py", "https://api.example.com/healthz"],
    "timeout_sec": 10
  }
}
```

### Mode C: One-Shot `at` (Self-Archiving)

```json
{
  "id": "verify-dns-cutover",
  "enabled": true,
  "schedule": {
    "kind": "at",
    "time": "2026-05-01T18:30:00Z"
  }
}
```

| Field | Type | Required | Description |
| :--- | :--- | :---: | :--- |
| `id` | `string` | Yes | Matches parent directory name (`[a-z0-9][a-z0-9_-]*`). |
| `enabled` | `boolean` | No | Defaults to `true`. Set `false` to pause without deleting. |
| `schedule.kind` | `string` | Yes | `"cron"`, `"interval"`, or `"at"`. |
| `schedule.expr` | `string` | `cron` | Standard 5-field cron expression (`min hour dom mon dow`). |
| `schedule.tz` | `string` | No | IANA timezone name for `cron` evaluation (defaults to `"UTC"` or host local timezone). |
| `schedule.every` | `string` | `interval` | Duration string (`"30s"`, `"5m"`, `"2h"`, `"1d"`), measured between completions. |
| `schedule.time` | `string` | `at` | ISO-8601 timestamp. Fires once at or after `time`, then moves the job directory to `jobs/.trash/`. |
| `check` | `object` | No | Optional pre-wake gatekeeper command (`command` argv array, optional `cwd`, `env`, `timeout_sec`). When omitted, every scheduled tick fires unconditionally. |

---

## 3. Zero-Token Stateful `check` Gatekeeper Protocol

When a trigger defines `check`, the scheduler executes `check.command` directly as a child process (without shell word-splitting) on every scheduled tick **before** waking the LLM.

### Scheduler -> `check` (`stdin`)

The scheduler writes one JSON object to the child process's `stdin` and closes the stream:

```json
{
  "now": "2026-05-01T14:15:00Z",
  "slot": "2026-05-01T14:15:00Z",
  "state": {
    "digest": "2948104921:41",
    "value": "a1b2c3d4e5f6\tHEAD"
  }
}
```

- `now`: Actual UTC wall-clock timestamp when the check started.
- `slot`: Scheduled tick timestamp that triggered this evaluation.
- `state`: Arbitrary JSON value returned by the previous successful check run (loaded from `state/jobs/<id>.json`), or `null` on the very first run.

### `check` -> Scheduler (`stdout`)

The check program inspects external or local state, compares against the incoming `state` cursor, writes **a single JSON line** to `stdout`, and exits with code `0`:

```json
{
  "ready": true,
  "state": {
    "digest": "8831209412:41",
    "value": "f7e8d9c0b1a2\tHEAD"
  },
  "key": "origin-head-f7e8d9c0b1a2",
  "payload": {
    "prompt": "Upstream main advanced to a new commit.",
    "context": {
      "previous": "a1b2c3d4e5f6\tHEAD",
      "current": "f7e8d9c0b1a2\tHEAD"
    }
  }
}
```

| Output Field | Type | Required | Semantics |
| :--- | :--- | :---: | :--- |
| `ready` | `boolean` | Yes | Whether the trigger should wake the agent on this tick. |
| `state` | `any JSON` | Yes | Updated cursor persisted atomically to `state/jobs/<id>.json`. |
| `key` | `string` | No | Optional idempotency key; if identical to the last fired `key` for this job, duplicate enqueueing is suppressed. |
| `payload.prompt` | `string` | No | Dynamic instructions appended to `jobs/<id>/prompt.md` for this event. |
| `payload.context` | `any JSON` | No | Structured runtime observations attached directly to the queued event payload. |

### Exact Execution Rules

1. **`ready: false` (Zero-Token Fast Path)**:
   The scheduler atomically writes the returned `state` to `state/jobs/<id>.json` and finishes. Nothing is enqueued, and **zero LLM tokens are spent**. (See `examples/edge-watch.sh` for a reusable POSIX `sh` implementation that wraps any CLI command in this protocol.)
2. **`ready: true` (Wake Path)**:
   The scheduler persists the new `state` (and `key`, if provided), reads `jobs/<id>/prompt.md`, attaches `payload.prompt` and `payload.context`, and pushes a `"source": "trigger"` event (`priority: 30`) into the Unified Event Queue (Module 01). If `schedule.kind == "at"`, the job directory is then moved to `jobs/.trash/<id>-<ts>/`.
3. **Non-Zero Exit, Invalid JSON, or Timeout**:
   The scheduler leaves the existing `state` cursor untouched so transient network blips cannot corrupt baselines, logs `stderr` locally, applies exponential retry backoff, and only enqueues a system health warning if consecutive failures cross a configured threshold (e.g., 5 consecutive errors).

---

## Minimal Implementation Checklist

- [ ] Directory scanner loading `jobs/<id>/{job.json, prompt.md}` and ignoring disabled jobs and `jobs/.trash/`.
- [ ] Unified timer loop evaluating `cron`, `interval`, and one-shot `at` schedules.
- [ ] Child-process `check` runner piping `{"now", "slot", "state"}` to `stdin` and parsing `{"ready", "state", "key", "payload"}` from `stdout`.
- [ ] Atomic cursor persistence under `state/jobs/<id>.json` and automatic `.trash/` archival for fired `at` jobs.
