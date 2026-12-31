# Layer 2: Active pulse

Goal: track deadlines, recurring patrols, and follow-ups reliably over months, read the schedule only when needed, stay silent when healthy, and consume zero tokens between wakeups.

## Why one ledger and one timer

Independent cron jobs for every check create three failure modes:

- Periodic model wakeups spend tokens even when nothing needs action.
- Separate jobs fire concurrently, touch shared files, and lack awareness of each other's outcomes.
- Schedules scatter across crontabs, unit files, and helper scripts, drifting away from current priorities.

Layer 2 consolidates autonomous scheduling into two components: an on-demand Markdown ledger (`pulse.md`) and a single-hop timer command (`next`).

## Three-ledger orthogonality (`pulse.md` vs. personal to-do vs. `mind`)

Keep task tracking clean by assigning every item to exactly one ledger with zero duplication:

| Ledger | Owns | Read / write pattern |
| :--- | :--- | :--- |
| **`pulse.md`** | Work requiring the agent to inspect, execute, follow up, or patrol on a schedule | Read on demand during wakeups, planning, or turn wrap-up (never injected on every turn) |
| **Personal to-do app** *(optional)* | Purely manual human errands (TickTick, Todoist, Apple Reminders, etc.) | Updated when the user needs a human-facing reminder; never duplicated into `pulse.md` |
| **Deferred-mention queue (`mind`)** *(optional)* | Short notes strictly for *"bring this up to the user at a good moment"* (next chat, after work, low interruption cost) | Never used as a backlog for background engineering or routine patrols |

If the user does not use an external to-do app, dated reminders handled by the agent stay in `pulse.md` alone.

### Dual-section single-line format

`pulse.md` is divided into two sections (`## Follow-ups` and `## Patrols`), with one item per line pointing to a single owning skill or task path:

```markdown
## Follow-ups
- staging-tls-renew [next: 2026-05-01]: Renew staging TLS certificate and verify HTTPS handshake -> skill:ops-cert
- upstream-pr-check [next: 2026-04-22]: Check maintainer feedback on PR #412 -> skill:ops-git

## Patrols
- morning-brief [every: daily 08:30]: Check calendar, urgent inbox items, and overdue tasks -> skill:daily-brief
- pulse-edge-watch [every: 30m daemon]: Run zero-token local health and external state diff checks -> skill:ops-health
- core-selfcheck [every: daily | last: 2026-04-15]: Silently verify runtime health and quota status; investigate only on real faults -> skill:ops-health
- offline-dreaming [every: daily 04:00 | last: 2026-04-15]: Run scheduled offline L1->L2 consolidation, L0 summary refresh, and workspace sweep -> skill:dreaming
- backup-verify [every: Sun | last: 2026-04-12]: Verify off-site backup integrity and test sample restore -> skill:ops-backup
- budget-review [every: monthly 25 | last: 2026-03-25]: Reconcile recurring subscriptions and cloud spend -> skill:finance-review
```

### Machine-verifiable date gate

A lightweight local validator checks `pulse.md` without calling a model:

- **Follow-ups**: every line carries `[next: YYYY-MM-DD]` and a short slug. Once a follow-up reaches a terminal state, log the outcome in `diary/YYYY-MM-DD.md` and delete the line from `pulse.md`.
- **Patrols**: fixed-clock daily routines (`every: daily HH:MM`, `every: daily HH:MM-HH:MM`, `every: workday HH:MM-HH:MM`) and background daemons (`every: 30m daemon`) require no `last:` field. Every other cadence (`daily` without a clock window, `2d`/`3d`/`7d`/`14d`, weekday schedules, `monthly`, `yearly`) must carry `| last: YYYY-MM-DD`.
- **Single source for patrol dates**: `pulse.md` is the sole authority for when each patrol last ran; domain skills do not duplicate static last-run dates.
- Missing dates or overdue entries trigger deterministic `pulse_missing_date` / `pulse_overdue` alerts via Layer 3 edge watching.

### Silent self-check patrol and four decision gates

- **Zero routine "all clear" spam**: A daily silent `core-selfcheck` inspects local service health and background quota samples, logs a single objective line to `diary/YYYY-MM-DD.md`, and stays silent when healthy. Investigate and notify the user only when a genuine anomaly, hard quota alert, or user-visible friction appears.
- **Autonomous execution vs. user decision gates**: Within already-agreed scope, carry engineering work, bug fixes, and self-maintenance through to completion without interrupting for intermediate permission. Escalate to the user with concrete options only at four gates: **direction**, **taste/UX**, **budget**, and **external publication**.

### Prioritization and follow-up decay

When multiple items are due at once, order execution by urgency and impact (live incidents and timed obligations first, recurring maintenance and ongoing projects next, waiting items and open-ended exploration last):

- Time-windowed routines (such as a timed daily briefing) are skipped once their natural window passes rather than delivered late.
- Pending user confirmations follow tiered decay: time-sensitive blockers follow up the same or next day; routine check-ins follow up once after 2–3 days and archive cleanly after 5–7 days of inactivity so the ledger never accumulates dead entries.

## Single-hop `next` timer

Before ending an autonomous turn, the agent arms exactly one future wakeup and exits.

```mermaid
stateDiagram
    [*] --> Sleeping: "no process, 0 tokens"
    Sleeping --> Awake: "OS timer fires"
    Awake --> Working: "read pulse.md and diary, run due items"
    Working --> Reconciling: "update pulse.md and diary"
    Reconciling --> Armed: "compute earliest due, call next"
    Armed --> Sleeping: "exit"
```

```text
Usage: next <when> <reason>

  when    ISO-8601 timestamp ("2026-04-15T09:00:00+08:00") or offset ("+45m", "+6h")
  reason  short text, stored in state/next.json

1. Reject any time that is not in the future.
2. Write state/next.json atomically:
   {"wake_at": "2026-04-15T09:00:00+08:00",
    "reason": "Morning briefing and cert renewal check",
    "armed_at": "2026-04-14T23:10:02+08:00"}
3. Replace the previously armed one-shot OS timer
   (launchd, systemd-run, at, or schtasks, depending on the host OS).
4. Exit 0.
```

To select `<when>`, take the earliest upcoming due item, bounded by the next scheduled offline consolidation slot so the agent always checks in at least once per day. If a non-urgent item falls inside quiet hours, defer it to the first active window afterward. Never use `next` to poll in-flight subagents or background shell commands; completion notifications wake the session reactively.

## Missed wakeups (watchdog)

If the host sleeps across a scheduled timestamp, a lightweight OS-level watchdog runs every six hours, inspects `state/next.json`, and fires a wakeup only when `wake_at` is in the past and no run has occurred since. When the schedule is healthy, the watchdog exits silently at zero token cost.

## Wake prompt

The timer starts the coding CLI headlessly with a minimal trigger prompt referencing `pulse.md` and `<reason>`. All operational state lives on disk, so the wake prompt itself remains stateless.
