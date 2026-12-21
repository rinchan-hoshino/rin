# pulse.md

> Single source of truth for scheduled work, recurring checks, and waiting items.
> Format: `- [ ] **YYYY-MM-DD[ HH:MM]** | Description `[id:slug]` `[every:7d]` `[tags:...]`

## Q1 · Urgent & Important (Hard Deadlines)

- [ ] **2026-05-01 09:00** | Renew staging TLS certificate `[id:tls-renew]` `[tags:ops]`

## Q2 · Important, Not Urgent (Recurring & Maintenance)

- [ ] **2026-04-20 10:00** | Weekly backup integrity verification `[id:backup-check]` `[every:7d]` `[tags:ops]`
- [ ] **2026-04-25 20:00** | Monthly subscription and budget review `[id:budget-review]` `[monthly:25]` `[tags:finance]`
- [ ] **2026-04-16 02:30** | Nightly Dreaming consolidation & workspace cleanup `[id:dreaming]` `[every:1d]` `[tags:memory]`

## Q3 · Waiting & Follow-Ups (External Dependencies)

- [ ] **2026-04-22 14:00** | Follow up on upstream issue response if still quiet `[id:issue-followup]` `[waiting]`

## Q4 · Someday & Backlog (No Dedicated Wakeup)

- [ ] **2026-06-01** | Evaluate static site generator options for personal notes `[id:notes-ssg]` `[tags:ideas]`

---

## Recently Completed (Prune Weekly During Dreaming)

- [x] **2026-04-14** | Initialize Layer 1 + Layer 2 workspace `[id:init-setup]` `[done:2026-04-14]`
