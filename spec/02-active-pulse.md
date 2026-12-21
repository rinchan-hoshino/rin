# Layer 2: Active pulse

Goal: remember deadlines, recurring checks and follow-ups over weeks, and spend no tokens in the minutes between wakeups.

## Why not a pile of cron jobs

The obvious setup is a dozen cron entries: check mail every 15 minutes, a morning briefing, a weekly review, a package check every two hours. Three things went wrong when I thought about it that way.

- Waking a model every 15 minutes is 96 cold starts a day, most of them with nothing to do.
- Independent jobs fire at the same moment, touch the same files, and don't know what the others just did.
- The schedule ends up spread over crontabs, unit files and code, and drifts away from what I actually need to do.

So there are two things instead: one ledger, `pulse.md`, and one command, `next`.

## pulse.md

`pulse.md` is the only place future work is written down. It's an Eisenhower matrix with a strict line format, so a short script can validate it without a model.

| Quadrant | Meaning | Effect on scheduling |
| :--- | :--- | :--- |
| Q1 urgent and important | Hard deadlines, live incidents | Sets the earliest `next` wakeup |
| Q2 important, not urgent | Recurring maintenance, learning, weekly reviews | Batched into calm daytime windows |
| Q3 waiting | Deliveries, replies, pending PRs | Checked after the `due` time, or by a Layer 3 `once` trigger |
| Q4 someday | Ideas and backlog | Never causes a wakeup |

Line format:

```markdown
- [ ] **2026-04-15 09:00** | Renew domain certificate `[id:cert-renew]` `[tags:ops]`
- [ ] **2026-04-18** | Weekly dependency audit `[id:dep-audit]` `[every:7d]`
- [ ] **2026-04-20** | Follow up on vendor invoice `[id:inv-04]` `[waiting]`
- [x] **2026-04-12** | Verify off-site backup `[id:backup-ok]` `[done:2026-04-12]`
```

- A date is `YYYY-MM-DD` (meaning the morning window, say 09:00) or `YYYY-MM-DD HH:MM` in local time.
- Recurrence tags are `[every:1d]`, `[every:7d]`, `[weekly:sat]`, `[monthly:01]`. When a recurring item is done, advance its date in place. Don't add a second line.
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

Choosing the time: take the earliest due item among Q1, Q2 and Q3 that isn't done, and the nightly dreaming slot as an upper bound so there is always a wakeup within a day. If that time falls inside quiet hours and the item isn't a Q1 alert, push it to the first calm moment after.

## Missed wakeups

A laptop that was asleep at the wrong time misses its timer. A watchdog runs every six hours from the OS scheduler, reads `state/next.json`, and starts a wakeup only if `wake_at` is in the past and nothing has run since. If the timer was fine it does nothing and costs nothing.

## Wake prompt

The timer starts the coding CLI headless with a short prompt: read `pulse.md`, handle what is due, reason is `<reason>`. Everything else comes from the files, so the prompt never needs to carry state.

`INSTALL_PROMPT.md` describes how to build `next` for your OS. A shell script is enough.
