# Layer 2: Active pulse

Goal: remember deadlines, recurring checks, and follow-ups over weeks, keep zero double-bookkeeping with your personal to-do app, and spend no tokens between wakeups.

## Why not a pile of cron jobs

The obvious setup is a dozen cron entries: check mail every 15 minutes, a morning briefing, a weekly review, a package check every two hours. Three things go wrong:

- Waking a model every 15 minutes is 96 cold starts a day, most of them with nothing to do.
- Independent jobs fire at the same moment, touch the same files, and don't know what the others just did.
- The schedule spreads across crontabs, unit files, and code, drifting away from what actually matters.

So there are two things instead: one ledger, `pulse.md`, and one command, `next`.

## The pure trio and zero double-bookkeeping

`pulse.md` is part of the workspace's pure trio (`AGENTS.md` + `pulse.md` + `skills/`). It holds **only** work the agent actively tracks or executes — items with a daily/recurring rhythm, an explicit due or review date, or active in-flight work.

Keep a strict orthogonal split with your personal to-do app (TickTick, Todoist, Apple Reminders, etc.):

| Where it lives | What belongs here | Examples |
| :--- | :--- | :--- |
| **`pulse.md`** | Agent-driven routines, recurring checks, in-flight builds, and dated follow-ups | TLS cert renewal check, weekly backup audit, nightly Dreaming, waiting on a PR |
| **Personal to-do app** | Purely manual human tasks that need no agent execution | Filing annual taxes, renewing a passport, picking up a prescription |

Never copy the same item into both places. When an item in `pulse.md` finishes, delete it (or advance its recurrence date in place) so the file stays short and current.

## pulse.md

`pulse.md` is an Eisenhower matrix with a strict single-line format, so a local script can validate dates and flag overdue items without calling a model.

| Quadrant | Meaning | Effect on scheduling |
| :--- | :--- | :--- |
| Q1 urgent and important | Hard deadlines, live incidents | Sets the earliest `next` wakeup |
| Q2 important, not urgent | Recurring maintenance, learning, weekly reviews | Batched into calm daytime windows |
| Q3 waiting | Deliveries, replies, pending PRs | Checked after the `due` date, or by a Layer 3 `once` trigger |
| Q4 someday | Exploration and backlog | Never causes a wakeup, still carries a next-review date |

### Mandatory date rule for non-daily items

Every item that is not a daily routine must carry a machine-verifiable date — an explicit due date, a next-check date, or a last-completed date for recurring tasks. Undated floating words like "whenever" or "someday" are rejected by the local checker because they silently rot.

Line format:

```markdown
- [ ] **2026-04-15 09:00** | Renew staging TLS certificate `[id:cert-renew]` `[tags:ops]` -> ops-cert
- [ ] **2026-04-18** | Weekly dependency audit `[id:dep-audit]` `[every:7d]` `[last:2026-04-11]` -> ops-deps
- [ ] **2026-04-20** | Follow up on vendor invoice `[id:inv-04]` `[waiting]` -> finance-review
- [ ] **2026-05-01** | Evaluate static site generator options `[id:notes-ssg]` `[next:2026-05-01]` -> writing
```

- **One item, one line, one skill**: point each line at the single skill that owns its procedure rather than stuffing instructions into `pulse.md`.
- Dates are `YYYY-MM-DD` (morning window, e.g., 09:00) or `YYYY-MM-DD HH:MM` in local time.
- Recurrence tags (`[every:1d]`, `[every:7d]`, `[weekly:sat]`, `[monthly:01]`) advance their date in place when completed — never append a duplicate line.
- `[id:slug]` lets diary entries and subagents refer to a task without ambiguity.

## next

At the end of each turn I arm exactly one future wakeup and exit.

```mermaid
stateDiagram-v2
    [*] --> Sleeping: "no process, no tokens"
    Sleeping --> Awake: "OS timer fires"
    Awake --> Working: "read pulse.md and diary, run what is due"
    Working --> Reconciling: "update pulse.md"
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
   (launchd, systemd-run, at or schtasks, whichever the machine has).
4. Exit 0.
```

Choosing the time: take the earliest due item among Q1, Q2, and Q3 that isn't done, with the nightly Dreaming slot as an upper bound so there is always a wakeup within a day. If that time falls inside quiet hours and the item isn't a Q1 alert, push it to the first calm moment after.

## Missed wakeups

A laptop that was asleep at the wrong time misses its timer. A watchdog runs every six hours from the OS scheduler, reads `state/next.json`, and starts a wakeup only if `wake_at` is in the past and nothing has run since. If the timer was fine it does nothing and costs nothing.

## Wake prompt

The timer starts the coding CLI headless with a short prompt: read `pulse.md`, handle what is due, reason is `<reason>`. Everything else comes from the files, so the prompt never needs to carry state.

`INSTALL_PROMPT.md` describes how to build `next` for your OS. A shell script is enough.
