# pulse.md

> The one place future work is written down: scheduled work, recurring checks, waiting items.
> Format: `- [ ] **YYYY-MM-DD[ HH:MM]** | Description `[id:slug]` `[every:7d]` `[tags:...]`

## Q1: Urgent and important (hard deadlines)

- [ ] **2026-05-01 09:00** | Renew staging TLS certificate `[id:tls-renew]` `[tags:ops]`

## Q2: Important, not urgent (recurring and maintenance)

- [ ] **2026-04-20 10:00** | Weekly backup integrity verification `[id:backup-check]` `[every:7d]` `[tags:ops]`
- [ ] **2026-04-25 20:00** | Monthly subscription and budget review `[id:budget-review]` `[monthly:25]` `[tags:finance]`
- [ ] **2026-04-16 02:30** | Nightly dreaming and workspace cleanup `[id:dreaming]` `[every:1d]` `[tags:memory]`

## Q3: Waiting (external dependencies)

- [ ] **2026-04-22 14:00** | Follow up on upstream issue response if still quiet `[id:issue-followup]` `[waiting]`

## Q4: Someday (never causes a wakeup)

- [ ] **2026-06-01** | Evaluate static site generator options for personal notes `[id:notes-ssg]` `[tags:ideas]`

---

## Recently completed (pruned weekly by dreaming)

- [x] **2026-04-14** | Initialize Layer 1 + Layer 2 workspace `[id:init-setup]` `[done:2026-04-14]`
