# Layer 1: Brain and memory

Goal: a durable identity and long-term memory made of plain Markdown, without filling the context window.

## Four kinds of memory

| What | Path | When it's read | How it changes |
| :--- | :--- | :--- | :--- |
| Constitution | `AGENTS.md` | Every session | Rarely, and with a reason |
| Skills | `skills/<name>/SKILL.md` | Index at boot, full file on demand | When a workflow changes |
| Diary | `diary/YYYY-MM-DD.md` | Recent days, for context | Append-only during the day |
| Dreaming | a nightly routine | Once a night | Moves diary content into skills, prunes |

```mermaid
flowchart LR
    A["AGENTS.md + skill index"] --> B["Session"]
    B -->|"reads when triggered"| C["skills/*/SKILL.md"]
    B -->|"appends"| D["diary/YYYY-MM-DD.md"]
    D -->|"nightly dreaming"| E["distill and prune"]
    E --> C
    E -.->|"rare edits"| A
```

## AGENTS.md

This file is in the prompt on every turn, so I keep it under 150 lines. It holds:

1. Working principles (keep things simple, verify before claiming, batch independent tool calls).
2. Hard boundaries: privacy between DM and group, confirmation before irreversible or external actions.
3. Pointers to the pulse ledger and to subagent dispatch.
4. Optional persona and tone. Subagents skip this part so they stay on the task.

It does not hold API recipes or shell one-liners (those go in skills), dated reminders (`pulse.md`), or history (`diary/`).

## Skills

Putting every manual in the prompt wastes tokens and makes the model follow instructions worse. So each skill starts with a few lines of frontmatter, and only `name`, path and `description` are shown at boot, roughly 15 to 25 tokens each. When a request matches a description, I read the whole file first.

```yaml
---
name: finance-review
description: Use when reviewing monthly budgets, recurring subscriptions or expense logs.
---
# Finance review

## Source of truth
- `data/expenses.csv`

## Procedure
1. ...

## Known pitfalls
- ...
```

Keep one skill to one domain. When a file passes about 300 lines, move lookup tables into a sibling `reference.md` that is read only when needed.

## Diary

Each day gets a file with short timestamped entries: facts, decisions and open loops. No tool dumps, no transcripts.

```markdown
# 2026-04-12

## 09:15 Morning check
- Calendar has two meetings today (14:00 design review, 16:30 dentist).
- Staging TLS certificate expires soon. Added a Q1 item to `pulse.md`.

## 18:40 Backup audit
- Weekly off-site backup finished, 42.3 GB, no errors.
- Decision: 14-day retention instead of 30 to stay in the storage tier.
```

I use plain files instead of a vector database because I can `grep` an exact date or amount, a person can correct a wrong fact in seconds, and git gives history for free.

## Dreaming

File-based memory rots without upkeep: stale notes, the same mistake repeated, scratch files nobody removed. Once a night, during quiet hours, a scheduled run does this:

1. Moves lasting facts and preferences from the diary into the right skill.
2. If I made a repeatable mistake, writes a short rule about its root cause under that skill's `Known pitfalls`.
3. Checks that every open loop in the diary is in `pulse.md` or closed.
4. Deletes expired scratch files, merges duplicate notes, fixes broken links, flags skills past their size budget.
5. Appends a 3 to 5 line `## Dreaming summary` to the day's diary.

It must be safe to run twice in one day, and it stays silent unless something is critical. It may fix typos in `AGENTS.md`, but structural changes to the constitution go to a human to review. The checklist is in [templates/dreaming.md](../templates/dreaming.md).
