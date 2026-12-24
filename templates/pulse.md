# pulse.md

> The single ledger for agent-tracked work: scheduled checks, recurring routines, and dated follow-ups.
> Orthogonal split: purely manual personal tasks belong in your personal to-do app (e.g., TickTick, Todoist, Apple Reminders), never duplicated here.
> Mandatory date rule: every non-daily item must carry a machine-verifiable date (`YYYY-MM-DD` or `YYYY-MM-DD HH:MM`).
> Format: `- [ ] **YYYY-MM-DD[ HH:MM]** | Description `[id:slug]` `[every:7d]` `[tags:...]` -> skill-name`

## Q1: Urgent and important (hard deadlines)

- [ ] **2026-05-01 09:00** | Renew staging TLS certificate `[id:tls-renew]` `[tags:ops]` -> ops-cert

## Q2: Important, not urgent (recurring and maintenance)

- [ ] **2026-04-20 10:00** | Weekly backup integrity verification `[id:backup-check]` `[every:7d]` `[last:2026-04-13]` -> ops-backup
- [ ] **2026-04-25 20:00** | Monthly subscription and budget review `[id:budget-review]` `[monthly:25]` `[last:2026-03-25]` -> finance-review
- [ ] **2026-04-16 02:30** | Lightweight nightly dreaming and workspace sweep `[id:dreaming]` `[every:1d]` -> dreaming

## Q3: Waiting (external dependencies)

- [ ] **2026-04-22 14:00** | Follow up on upstream issue response if still quiet `[id:issue-followup]` `[waiting]` -> ops-issues

## Q4: Someday (never causes a wakeup, still carries a review date)

- [ ] **2026-06-01** | Evaluate static site generator options for personal notes `[id:notes-ssg]` `[next:2026-06-01]` -> writing

---

## Recently completed (pruned weekly by dreaming)

- [x] **2026-04-14** | Initialize Layer 1 + Layer 2 workspace `[id:init-setup]` `[done:2026-04-14]`
