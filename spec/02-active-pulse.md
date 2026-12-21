# Layer 2 · Active Pulse (`pulse.md` + Single-Hop `next`)

> **Goal**: Give an agent reliable, long-horizon autonomy—remembering deadlines, recurring checks, and follow-ups—while burning **0 tokens** during every idle minute between wakeups.

---

## 1. The Problem with Traditional Cron Loops

Most autonomous agent setups schedule 10–30 independent cron jobs ("check email every 15m", "morning briefing at 08:00", "weekly review on Sunday", "follow up on package every 2h"). This fails quickly:

- **Token burn**: Waking an LLM every 15 minutes costs ~96 cold-start prompt loads per day even when nothing is due.
- **Collision & amnesia**: Independent crons wake simultaneously, race over shared files, and have no awareness of what another cron just did 5 minutes ago.
- **Configuration sprawl**: Schedules live scattered across crontabs, systemd units, and code, drifting out of sync with the agent's actual priorities.

Layer 2 replaces scattered crons with **two primitives**:
1. A single human- and machine-readable task ledger: `pulse.md`.
2. A single-hop biological clock: `next`.

---

## 2. `pulse.md` — The 4-Quadrant Task Ledger

`pulse.md` is the **single source of truth** for everything the agent plans to do in the future. It uses the Eisenhower Matrix (`Q1–Q4`) with strict, machine-verifiable date syntax.

### Quadrant Semantics

| Quadrant | Meaning | Scheduling Behavior |
| :--- | :--- | :--- |
| **Q1 · Urgent & Important** | Hard deadlines, active incidents, time-sensitive actions | Drives the earliest `next` wakeup; interrupts low-priority work |
| **Q2 · Important, Not Urgent** | Recurring maintenance, learning, weekly reviews, refactors | Batched into calm daytime windows or scheduled maintenance slots |
| **Q3 · Waiting & Follow-Ups** | External dependencies (deliveries, replies, pending PRs) | Checked only after `due:` date/time or via Layer 3 `once: true` triggers |
| **Q4 · Someday & Backlog** | Ideas, low-priority wishlist, long-term explorations | Never triggers a dedicated wakeup; reviewed during periodic sweeps |

### Machine-Verifiable Syntax Contract

Every actionable line in `pulse.md` follows a deterministic Markdown checkbox format so a plain script can parse and validate it without an LLM:

```markdown
- [ ] **2026-04-15 09:00** | Renew domain certificate `[id:cert-renew]` `[tags:ops]`
- [ ] **2026-04-18** | Weekly dependency audit `[id:dep-audit]` `[every:7d]`
- [ ] **2026-04-20** | Follow up on vendor invoice reply `[id:inv-04]` `[waiting]`
- [x] **2026-04-12** | Verify off-site backup `[id:backup-ok]` `[done:2026-04-12]`
```

#### Date & Recurrence Rules
- **Absolute date**: `YYYY-MM-DD` (defaults to the agent's local morning window, e.g., `09:00`).
- **Absolute timestamp**: `YYYY-MM-DD HH:MM` (24-hour local time or explicit ISO-8601 offset).
- **Recurrence tags** (optional): `[every:1d]`, `[every:7d]`, `[weekly:sat]`, `[monthly:01]`. When completed, the agent advances the date in place rather than duplicating the line.
- **Stable ID**: `[id:short-slug]` allows logs, diaries, and subagents to reference tasks unambiguously.

---

## 3. Single-Hop `next` — The Biological Clock

Instead of running on a fixed polling interval, the agent schedules **only its own single next wakeup** at the end of every active turn, then exits completely.

```mermaid
stateDiagram-v2
    [*] --> Sleeping: "0 tokens / no running process"
    Sleeping --> Awake: "OS one-shot timer fires"
    Awake --> Executing: "Read pulse.md + diary -> run due tasks"
    Executing --> Reconciling: "Update pulse.md (complete / advance / add)"
    Reconciling --> Armed: "Compute earliest next wakeup -> call next()"
    Armed --> Sleeping: "Exit process (0 tokens)"
```

### The `next` CLI Contract

```text
Usage:
  next <when> <reason>

Arguments:
  when     ISO-8601 timestamp (e.g. "2026-04-15T09:00:00+08:00")
           or relative duration (e.g. "+45m", "+6h")
  reason   Short human-readable explanation stored in state/next.json

Behavior:
  1. Validates that <when> is strictly in the future.
  2. Atomically writes state/next.json:
     {
       "wake_at": "2026-04-15T09:00:00+08:00",
       "reason": "Morning briefing + Q1 cert renewal check",
       "armed_at": "2026-04-14T23:10:02+08:00"
     }
  3. Replaces any previously armed one-shot OS timer (launchd / systemd-run / at / schtasks).
  4. Exits 0.
```

### Wakeup Algorithm (Pseudocode)

```python
def end_of_turn_schedule(pulse_items, now, quiet_hours):
    due_times = []
    for item in pulse_items:
        if item.quadrant in ("Q1", "Q2", "Q3") and not item.completed:
            due_times.append((item.next_due, item.title))

    # Always include the nightly Dreaming window as a floor
    due_times.append((next_dreaming_time(now), "Nightly Dreaming consolidation"))

    # Pick the earliest upcoming timestamp
    wake_at, reason = min(due_times, key=lambda x: x[0])

    # Respect quiet hours for non-urgent items
    if is_in_quiet_hours(wake_at, quiet_hours) and not is_q1_hard_deadline(wake_at):
        wake_at = end_of_quiet_hours(wake_at, quiet_hours)

    # Guard against tight accidental loops (minimum cooldown, e.g. 5 minutes)
    wake_at = max(wake_at, now + timedelta(minutes=5))

    arm_os_oneshot_timer(wake_at, reason)
```

---

## 4. Resilience: Watchdog & Missed-Wakeup Recovery

Laptops sleep, desktops reboot, and processes can crash before calling `next`. A tiny, zero-token OS watchdog (running via native cron/launchd every 3–6 hours) guarantees the pulse never dies:

```python
# Zero-token watchdog script (runs via OS scheduler, never calls LLM unless needed)
state = read_json("state/next.json")
if state is None or now() > parse_iso(state["wake_at"]) + timedelta(minutes=10):
    trigger_agent_wakeup(reason="Watchdog recovery: missed or missing next schedule")
# Otherwise: exit 0 silently (0 tokens)
```

---

## 5. Invariants

1. **At most one active timer**: Calling `next` always overwrites the previous single-hop timer—no timer accumulation.
2. **Every wake cycle must re-arm**: Before exiting, the agent verifies `state/next.json` points to a future timestamp.
3. **Zero-token sleep**: Between `exit` and the next OS timer firing, no LLM session or polling loop runs.
4. **External interrupts coalesce cleanly**: If a Layer 3 event (such as an IM message) wakes the agent early, the agent handles the message, optionally checks if any Q1 item is also due, and re-arms `next` before exiting.
