---
name: dreaming
description: Use during the lightweight nightly quiet-hours pass to review pending facts in memory.sqlite, verify modified docs, reconcile pulse.md, and sweep workspace entropy.
---

# Lightweight nightly dreaming

Run once a night during quiet hours. Send no chat messages unless you find a critical Q1 problem.
Assume L1→L2 event consolidation runs incrementally in the background; this pass focuses on verification, doc consistency, and entropy reduction.

## 1. Check pending facts and recent diffs
- If `memory.sqlite` is enabled, query unconfirmed `state='pending'` facts.
- Read today's `diary/YYYY-MM-DD.md` (and yesterday's if anything carried over) plus recently modified skill/reference files.

## 2. Reconcile rules, skills, and pointers
- Promote 100% clear, confirmed redlines or recurring habits into `rules.json` (with a correction log entry) instead of patching `AGENTS.md`.
- Sync clear factual updates into the single owning `skills/<domain>/SKILL.md` or `references/` file. Never duplicate the same rule across two skills.
- Hard guardrails: **never auto-edit `AGENTS.md`**, and **never strip the top `memory(entity: ...)` pointer** from any project `FEATURE_MAP.md`.

## 3. Reconcile pulse.md
- Every open loop in the diary should have a dated item in `pulse.md`, or be closed.
- Advance finished recurring items in place and remove completed items older than 7 days.
- Verify every non-daily item carries a valid `YYYY-MM-DD` or `YYYY-MM-DD HH:MM` date, and no purely manual personal reminders leaked in from the user's to-do app.

## 4. Sweep workspace entropy
- Move expired scratch files, superseded audit notes, and finished one-off drafts to the trash.
- Flag broken relative links and any `SKILL.md` over 300 lines for splitting.
- Confirm no `once` trigger is still armed after firing.

## 5. Queue human decisions, log, and arm `next`
- Batch user-facing `pending` facts, scope calls, or doc conflicts into a concise numbered daytime approval digest (do not wake the user at night).
- Append a 3 to 5 line `## Dreaming summary` to today's diary.
- Compute the earliest next wakeup, arm it with `scripts/next`, and exit.
