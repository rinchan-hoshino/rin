# Layer 1: Brain and memory

Goal: a durable identity and long-term memory that stays verifiable, zero-bloat, and prompt-cache friendly across months of daily use.

## Three-tier memory (Memory v2)

Plain Markdown alone works well on day one, but over months of daily chats two things happen: decisions get scattered across files, and long histories inflate the prompt. So memory is split into three tiers with a strict division of labor:

| Tier | Backing store | What lives here | Read / write contract |
| :--- | :--- | :--- | :--- |
| **L1 · Raw events** | `memory.sqlite` (event log) | Verbatim user messages and inbound events | Append-only; incrementally consolidated in the background |
| **L2 · Entity state** | `memory.sqlite` + unified `memory` tool | Structured state cards, locked decisions, and `pending` facts per entity (`owner`, `my-project`, etc.) | Reads are side-effect-free; writes go through a single-writer daemon enforcing evidence links back to L1 and a guard against overwriting locked decisions |
| **L3 · Markdown docs** | `AGENTS.md`, `pulse.md`, `skills/*/SKILL.md`, `diary/`, `FEATURE_MAP.md` | Always-on principles, active schedule, on-demand manuals, daily logs, and code structure maps | Human-readable, git-friendly; no shadow decision ledgers |

```mermaid
flowchart LR
    U["User messages & events"] -->|"append"| L1["L1 · Raw event stream (memory.sqlite)"]
    L1 -->|"background incremental merge"| L2["L2 · Entity state & decisions (single-writer + evidence chain)"]
    L2 -->|"14-day active summary at SessionStart"| S["Session"]
    R["rules.json (redlines & corrections)"] -->|"PreInvocation hook"| S
    M["L3 · Pure trio (AGENTS.md + pulse.md + skills/)"] -->|"on-demand read"| S
    S -->|"appends"| D["diary/YYYY-MM-DD.md"]
    D -->|"lightweight nightly Dreaming"| DR["Verify pending facts, sync docs & prune"]
    L2 -.->|"pending facts"| DR
    DR --> M
    DR -.->|"confirmed rules"| R
```

If you are just getting started, begin with L3 Markdown files alone. Add `memory.sqlite` (L1/L2) once you have multiple ongoing projects and want structured recall without hand-maintaining decision logs.

## The pure trio (L3)

The workspace converges on three core Markdown artifacts — no shadow status files (`DECISIONS.md`, `status.md`, `notes-copy.md`):

1. **`AGENTS.md` (constitution)**: Loaded on every turn, kept under 150 lines. Holds timeless working principles, hard boundaries, and pointers to `pulse.md` and subagent dispatch. Optional persona sits at the bottom so subagents can skip it. Never pile one-off exception patches into `AGENTS.md`.
2. **`pulse.md` (active schedule)**: The single ledger of agent-tracked tasks, recurring checks, and deadlines (see [Layer 2](02-active-pulse.md)).
3. **`skills/<name>/SKILL.md` (on-demand manuals)**: Domain workflows and references. Only `name`, path, and `description` (~15–25 tokens each) appear in the boot index; the full file is read only when triggered. Keep one skill to one domain; move large lookup tables into a sibling `references/` file.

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

### Project `FEATURE_MAP.md`

Each active code repository may keep a `FEATURE_MAP.md` at its root, strictly scoped to **code structure, module boundaries, and entry-point invariants**. Put a single-line pointer at the top referencing the L2 entity (for example, `Decisions & live state: memory(entity: "my-project")`) instead of maintaining a parallel decision list in Markdown.

## Zero-bloat context injection & external rule hooks

Two mechanisms keep the main prompt small and preserve prefix caching:

- **14-day active entity window (SessionStart)**: At session start (or after compaction), a hook injects only a compact summary of entities active in the last 14 days plus the focused entity's state card. Dormant projects cost zero tokens until queried through the `memory` tool.
- **External rule engine (`rules.json` + PreInvocation hook)**: Cross-session hard redlines, preferences, and recent corrections live in a structured `rules.json` (with an append-only correction log) rather than cluttering `AGENTS.md`. A `PreInvocation` hook injects a bounded `[Hard Redlines]` and `[Recent Corrections]` block before invocation. Editing a rule updates `rules.json` in place instead of stacking negative patches.

## Diary

Each day gets `diary/YYYY-MM-DD.md` with short timestamped entries: what happened, key outcomes, and open loops. No tool dumps or raw transcripts.

```markdown
# 2026-04-12

## 09:15 Morning check
- Calendar has two meetings today (14:00 design review, 16:30 dentist).
- Staging TLS certificate expires soon. Added a Q1 item to `pulse.md`.

## 18:40 Backup audit
- Weekly off-site backup finished, 42.3 GB, no errors.
- Decision: 14-day retention instead of 30 to stay in the storage tier.
```

## Lightweight nightly Dreaming

Because L1→L2 event consolidation runs incrementally in the background, the nightly Dreaming pass stays fast and lightweight during quiet hours:

1. **Review `pending` facts**: Inspect unconfirmed `state='pending'` items in `memory.sqlite`. Do not silently promote ambiguous user preferences.
2. **Reconcile modified docs**: Check recently touched `skills/*/SKILL.md`, `references/`, and `pulse.md` for drift, missing dates, or contradictions. Promote 100% clear recurring rules into `rules.json`.
3. **Sweep workspace entropy**: Remove expired scratch files and completed one-off drafts, fix broken links, and flag oversized skills.
4. **Protect the constitution**: Never auto-edit `AGENTS.md` or strip `FEATURE_MAP.md` entity pointers.
5. **Batch human decisions**: Stay silent during quiet hours. Collect user-facing pending facts, scope calls, or conflicts into a numbered daytime approval digest, and append a 3–5 line `## Dreaming summary` to today's diary.

It must be idempotent (safe to run twice in one day). The checklist is in [templates/dreaming.md](../templates/dreaming.md).
