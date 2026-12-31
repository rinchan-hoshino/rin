# 04 · Autonomous Pulse & Self-Scheduling

## Problem

An agent driven solely by user chat messages and static cron rules remains fundamentally reactive. Real operational ownership requires initiative across irregular timescales: checking back 20 minutes after kicking off a database migration, following up on an upstream pull request three days later, running weekly maintenance patrols when workload is light, and sleeping silently overnight when nothing needs attention.

Module 04 turns passive request-response execution into proactive agency using two simple mechanisms: an agent-maintained **`pulse.md`** ledger and dynamic single-hop **`self-wake`** scheduling via Module 03.

---

## Architecture Overview

```mermaid
flowchart LR
    WAKE["Wakeup Event (self-wake / patrol / wrap-up)"] --> READ["Read current time, workload & pulse.md"]
    READ --> TRIAGE["Rank due Follow-ups & Patrols"]
    TRIAGE --> ACT["Execute bounded work or spawn Subagent (08)"]
    ACT --> UPD["Update pulse.md dates & diary/YYYY-MM-DD.md"]
    UPD --> NEXT["Write next one-shot jobs/self-wake/ (at)"]
```

---

## 1. The `pulse.md` Ledger

`pulse.md` lives at the root of the workspace as a concise, human-editable Markdown file owned and updated by the agent. To keep conversational turns fast and prefix caches stable, `pulse.md` is **read on demand** during autonomous pulse turns, planning discussions, and turn wrap-ups rather than injected into every chat prompt.

It contains two orthogonal sections (see `templates/pulse.md`):

```markdown
# Pulse

## Follow-ups
- staging-migration-verify [2026-05-01]: Confirm background index build finished on staging -> skill:db-ops
- upstream-pr-412 [2026-05-04]: Check maintainer review comments on PR #412 -> skill:git-ops

## Patrols
- runtime-health [every: daily | last: 2026-04-30]: Verify disk headroom, failed trigger counts, and backup timestamps -> skill:ops-health
- dependency-audit [every: Mon | last: 2026-04-27]: Check security advisories across active repositories -> skill:sec-audit
- monthly-cost-review [every: monthly 01 | last: 2026-04-01]: Reconcile cloud and API usage reports -> skill:ops-billing
```

### Section Semantics

1. **`Follow-ups` (Dated In-Flight Items)**:
   - Tracks concrete multi-step commitments, pending external checks, and deferred follow-throughs.
   - Every entry carries an explicit ISO date (`[YYYY-MM-DD]`, or `[YYYY-MM-DD HH:MM]` when sub-day precision matters) indicating when the agent should next evaluate or advance it.
   - **Lifecycle**: As soon as a follow-up reaches completion (or is canceled), the agent deletes the line from `pulse.md` and records the outcome in `diary/YYYY-MM-DD.md`. `pulse.md` never accumulates completed historical tasks.

2. **`Patrols` (Recurring Responsibilities)**:
   - Tracks standing periodic inspections and self-maintenance routines.
   - Every entry carries its cadence alongside a machine-verifiable completion marker `| last: YYYY-MM-DD`.
   - **Lifecycle**: After completing a patrol, the agent updates `| last: YYYY-MM-DD` in place to today's date.

---

## 2. Context-Aware Priority Triage

Whenever the primary session runs an autonomous pulse turn (or wraps up a substantive work turn with spare budget), it evaluates pending work against current context rather than blindly executing a rigid checklist:

1. **Assess Time & Busyness**:
   - Check current local wall-clock time (active daytime hours vs. configured user quiet hours).
   - Check inbound queue depth and running subagents so background housekeeping never starves active user requests.
2. **Rank Candidates**:
   - **Tier 1**: Time-sensitive `Follow-ups` whose target timestamp has arrived (e.g., checking a deployment launched 20 minutes ago).
   - **Tier 2**: Overdue `Follow-ups` (`date <= today`) and time-critical daily `Patrols`.
   - **Tier 3**: Flexible weekly or monthly `Patrols` and low-urgency workspace maintenance, scheduled preferentially during low-activity windows.
3. **Execute & Delegate Cleanly**:
   - Quick checks execute directly; heavy engineering or research tasks spawn an asynchronous background subagent (Module 08) so the primary session finishes promptly.
   - **Silent When Healthy**: Routine patrols that find everything nominal update `| last: YYYY-MM-DD` silently without spamming the user's chat channels. The agent messages the user only when an actionable anomaly, milestone, or decision boundary arises (and respects quiet hours for non-urgent findings).

---

## 3. Dynamic Next-Hop Self-Scheduling (`jobs/self-wake/`)

Instead of polling at a fixed interval around the clock, the agent dynamically schedules its own next autonomous wakeup at the end of a pulse turn by writing (or updating) a standard Module 03 one-shot `at` trigger at `jobs/self-wake/`:

`jobs/self-wake/job.json`:
```json
{
  "id": "self-wake",
  "enabled": true,
  "schedule": {
    "kind": "at",
    "time": "2026-05-01T15:00:00Z"
  }
}
```

`jobs/self-wake/prompt.md`:
```markdown
Autonomous pulse wakeup. Read `pulse.md`, check current local time and active follow-ups/patrols, advance due items, and schedule the next `jobs/self-wake` timestamp before exiting.
```

### Adaptive Cadence Examples

| Operational Situation | Chosen `self-wake` Horizon |
| :--- | :--- |
| Waiting for a staging build or DNS propagation in progress | `+15m` to `+30m` |
| Normal daytime operation with upcoming afternoon follow-ups | `+2h` to `+4h` |
| Quiet hours / overnight with all daily patrols up to date | Next morning (e.g., `08:30` local time) |

### Watchdog Safety Net

To guarantee recovery even if an abrupt host reboot or tool failure interrupts a turn before `jobs/self-wake/` is re-armed, workspaces pair `self-wake` with a low-frequency fallback cron trigger (for example, `jobs/pulse-watchdog/` running every 4–6 hours with a lightweight `check` script that returns `ready: true` only when `jobs/self-wake/job.json` is absent or overdue). While `self-wake` is healthy, the watchdog costs zero tokens.

---

## Minimal Implementation Checklist

- [ ] Root `pulse.md` divided into dated `## Follow-ups` (`[YYYY-MM-DD]`) and stamped `## Patrols` (`| last: YYYY-MM-DD`).
- [ ] Pulse execution instructions guiding time-aware triage and silent nominal completion.
- [ ] Helper command or tool writing `jobs/self-wake/{job.json, prompt.md}` as a Module 03 `at` trigger.
- [ ] Optional zero-token `jobs/pulse-watchdog/` safety trigger checking that `self-wake` remains armed.
