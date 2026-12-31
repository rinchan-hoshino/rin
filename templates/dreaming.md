---
name: dreaming
description: Use during scheduled offline consolidation (dreaming) to drain L1 events into L2 entity state via chronological micro-batches, refresh deterministic L0 summaries, refine prompt/system-dynamic.md and skills, reconcile pulse.md, and commit an isolated text snapshot.
---

# Scheduled offline consolidation (Dreaming)

Run on a quiet-hours schedule (for example daily at 04:00). Stay silent during quiet hours unless a critical operational failure requires immediate attention. Optionally trigger a single lightweight daytime idle micro-batch (Stage 1 L1->L2 only, no document edits) when high-signal unconsolidated windows accumulate during busy days.

## Stage 1: Full-drain chronological L1->L2 micro-batches (`exec`)

1. **Snapshot before mutating**: Commit a pre-dreaming plain-text snapshot into the isolated snapshot repository (`brain-snapshots/`).
2. **Pack chronological micro-batches (`window_id ASC`)**: Drain all unconsolidated high-signal L1 windows in chronological order using decoupled budgets (for example, `<= 96 KiB` / `<= 50` windows of dialogue with 100% verbatim owner messages and head/tail truncation on long assistant replies, plus a separate `<= 32 KiB` involved-entity L2 snapshot). Pre-filter zero-owner windows (`consolidated_noop`) and pure noise (`consolidated_skipped`) at zero token cost without ever deleting raw L1 events.
3. **Propose evidence-linked L2 updates**: Read only the exported micro-batch bundle (never bulk-scan repos or full SQLite tables). Extract durable decisions, preferences, status changes, and entity facts into a structured ops JSON where every mutation cites its real L1 event sequence (`[s<seq>]`).
4. **Apply through the 6-gate single-writer commit**: Submit the ops JSON to the single-writer `memory` interface, enforcing:
   1. Entity / canonical alias and UTF-8 validation;
   2. Source-window `[s<seq>]` evidence verification;
   3. Non-owner decision downgrade to ordinary `fact`;
   4. `pinned=1` conflict redirect to `pending` (unless explicit owner override);
   5. Atomic `fact_ops` audit logging and marking windows `consolidated`;
   6. Monotonic `last_evidence_seq` anti-regression lock (older backlog writes archive as `superseded` instead of clobbering newer confirmed truth).
   The commit automatically refreshes deterministic zero-LLM L0 entity summaries (`summary_uptodate_op_id`) and expires stale temporary `status` records. Cap each worker run (e.g., `<= 4` micro-batches) and hand off cleanly to a fresh lightweight worker if more backlog remains.

## Stage 2: Prompt calibration and workspace sweep (when evolution signals exist or weekly)

Only when genuine rule evolution signals appeared or on a weekly cadence:

1. **Audit and refine**: Inspect `prompt/system-dynamic.md`, recently modified `skills/*/SKILL.md`, `references/`, `pulse.md`, and recent `diary/` entries:
   - Lift verified, cross-domain every-turn calibrations into `prompt/system-dynamic.md`;
   - Retire obsolete prompt crutches once locked into code + unit tests;
   - Sink domain-specific rules into the single owning `SKILL.md` or `references/` file and replace cross-skill duplicates with single-line pointers;
   - Enforce invariants: **never edit `prompt/system-static.md` or the synthesized `AGENTS.md`**, and **never remove the top L2 entity pointer** from any project `FEATURE_MAP.md`.
2. **Reconcile and snapshot**:
   - Verify every non-fixed-clock item in `pulse.md` carries a valid `YYYY-MM-DD` date and remove completed one-off follow-ups;
   - Move expired scratch artifacts and superseded drafts under `work/` to the system trash;
   - Commit the post-dreaming plain-text snapshot (`brain-snapshots/`) and refresh local search indices.

## Wrap-up

- Queue any ambiguous `pending` facts, scope trade-offs, or user-facing interaction changes into a short numbered daytime approval digest (`state/dreaming-digest-YYYY-MM-DD.md`).
- Append a concise 3-to-5 line `## Dreaming summary` to today's `diary/YYYY-MM-DD.md`.
- Arm the next wakeup via `scripts/next` and exit cleanly.
