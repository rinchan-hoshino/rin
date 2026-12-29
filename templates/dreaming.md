---
name: dreaming
description: Use during scheduled offline consolidation (dreaming) to batch-consolidate L1 events into L2 entity state, refresh deterministic L0 summaries, refine prompt/system-dynamic.md and skills, reconcile pulse.md, and commit an isolated text snapshot.
---

# Scheduled offline consolidation (Dreaming)

Run on a quiet-hours schedule (for example daily at 04:00). Stay silent during quiet hours unless a critical operational failure requires immediate attention.

## Stage 1: L1->L2 consolidation and L0 summary refresh (`exec`)

1. **Snapshot before mutating**: Commit a pre-dreaming plain-text snapshot into the isolated snapshot repository (`brain-snapshots/`).
2. **Pull prioritized L1 windows**: Read unconsolidated high-signal L1 event windows from the dual-lane cursor queue (recent-priority lane, e.g. 70% budget for the last 24h, plus historical backlog FIFO lane, e.g. 30% budget for older windows).
3. **Propose evidence-linked L2 updates**: Extract durable decisions, preferences, status changes, and entity facts into a structured ops payload where every mutation cites its source L1 event sequence (`[s<seq>]`).
4. **Apply through the single-writer gate**: Submit the payload to the single-writer `memory` interface, which enforces monotonic `event_seq` watermarks (preventing older backlog from overwriting newer state), redirects conflicts with `pinned=1` constraints to `pending`, validates UTF-8 integrity, refreshes deterministic pure-function L0 entity summaries, and archives expired temporary `status` entries.

## Stage 2: Prompt calibration and workspace sweep (`diverge` -> `exec`)

When new decisions, corrections, or periodic review intervals warrant cleanup:

1. **Read-only audit (`diverge`)**: Inspect `prompt/system-dynamic.md`, recently modified `skills/*/SKILL.md`, `references/`, `pulse.md`, and recent `diary/` entries. Produce an exact refinement plan:
   - Promote verified, cross-domain operational calibrations into `prompt/system-dynamic.md`;
   - Sink domain-specific rules into the single owning `SKILL.md` or `references/` file and replace cross-skill duplicates with single-line pointers;
   - Retire obsolete guardrails and remove broken links or completed drafts;
   - Enforce invariants: **never edit `prompt/system-static.md` or the synthesized `AGENTS.md`**, and **never remove the top L2 entity pointer** from any project `FEATURE_MAP.md`.
2. **Apply and reconcile (`exec`)**:
   - Apply approved edits to `prompt/system-dynamic.md`, `skills/`, and `pulse.md` (verify every non-fixed-clock item carries a valid `YYYY-MM-DD` date and remove completed one-off follow-ups);
   - Move expired scratch artifacts and superseded drafts under `work/` to the system trash;
   - Commit the post-dreaming plain-text snapshot (`brain-snapshots/`) and refresh local search indices.

## Wrap-up

- Queue any ambiguous `pending` facts, scope trade-offs, or user-facing interaction changes into a short numbered daytime approval digest (`state/dreaming-digest-YYYY-MM-DD.md`).
- Append a concise 3-to-5 line `## Dreaming summary` to today's `diary/YYYY-MM-DD.md`.
- Arm the next wakeup via `scripts/next` and exit cleanly.
