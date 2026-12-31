---
name: dreaming
description: Use during scheduled offline memory consolidation to reconcile unprocessed L1 events into L2 current-state cards in place, summarize the day in diary/, and tidy pulse.md and dynamic calibrations.
---

# Offline Memory Consolidation (Dreaming)

Run during scheduled quiet hours (for example via a nightly `jobs/nightly-dreaming/` trigger). Remain silent on user chat channels unless an urgent operational failure requires human intervention.

## Stage 1: Reconcile L1 Events into L2 State Cards In Place

1. **Fetch Unprocessed L1 Stream**:
   Read chronological L1 event entries where `consolidated = 0` in bounded batches, along with the current L2 state cards for entities referenced in those turns.
2. **Extract Durable Facts & Decisions**:
   Identify confirmed project state changes, environment facts, user preferences, and completed milestones. Ignore transient tool chatter and intermediate debugging noise.
3. **Overwrite L2 Cards In Place**:
   - Create a new L2 state card when a durable new project, service, person, or recurring workflow appears.
   - **Overwrite changed attributes directly** on existing L2 cards so every card reflects current truth without contradictory historical patches.
   - Remove expired temporary fields (for example, a short-lived incident that was resolved later in the log).
   - Record the supporting L1 `seq` IDs in each updated card's `provenance` list and mark the processed L1 rows `consolidated = 1`.

## Stage 2: Daily Journal & Workspace Hygiene

1. **Update `diary/YYYY-MM-DD.md`**:
   Append a concise summary of the day's completed milestones, notable decisions, and L2 cards updated during dreaming.
2. **Reconcile `pulse.md`**:
   Remove completed one-off items from `## Follow-ups`, ensure remaining follow-ups carry valid `YYYY-MM-DD` dates, and update `| last: YYYY-MM-DD` on the dreaming patrol entry.
3. **Calibrate Skills & Dynamic Prompt (When Needed)**:
   - When a recurring cross-domain lesson has been verified in practice, record a concise rule in `prompt/system-dynamic.md` (to take effect at the next idle session boundary via `sync-prompt.sh`) or inside the owning `skills/<domain>/SKILL.md`.
   - Retire prose reminders that have already been automated by deterministic scripts or tests.
   - Leave `prompt/system-static.md` untouched.
