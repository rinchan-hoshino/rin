---
name: dreaming
description: Use during the nightly quiet-hours pass to turn today's diary into lasting skills, reconcile pulse.md and sweep the workspace.
---

# Nightly dreaming

Run once a night during quiet hours. Send no chat messages unless you find a critical Q1 problem.

## 1. Read the diary
- Read `diary/YYYY-MM-DD.md` for today, and yesterday if something carried over.
- Pick out lasting facts, user preferences and workflow improvements.

## 2. Move them into skills
- A lasting preference or fact goes into the one skill it belongs to, `skills/<domain>/SKILL.md`.
- A repeatable mistake gets a short rule about its root cause under `## Known pitfalls` in that skill.
- Don't put the same rule in two skills.

## 3. Reconcile pulse.md
- Every open loop in the diary should have an item in `pulse.md`, or be closed.
- Advance finished recurring items. Remove completed items older than 7 days.
- Check that dates are valid `YYYY-MM-DD` or `YYYY-MM-DD HH:MM`.

## 4. Sweep the workspace
- Delete expired scratch files.
- Flag broken relative links and any `SKILL.md` over 300 lines for splitting.
- Make sure no `once` trigger is still armed after it fired.

## 5. Log it and arm the next wakeup
- Append a `## Dreaming summary` of 3 to 5 bullets to today's diary.
- Work out the earliest next wakeup, arm it with `scripts/next`, and exit.
