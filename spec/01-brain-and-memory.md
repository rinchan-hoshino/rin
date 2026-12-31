# Layer 1: Brain and memory

Goal: a durable identity and long-term memory architecture that stays verifiable, compact, and prefix-cache friendly across months of continuous operation.

## Static/dynamic prompt synthesis at session boundaries

The root instruction file (`AGENTS.md`, or a symlink to the filename expected by the local coding CLI) is a synthesized artifact produced from two source files:

1. **`prompt/system-static.md`** (user-owned): timeless rules, safety boundaries, architectural wiring, and optional persona slots. The agent reads it and never edits it automatically.
2. **`prompt/system-dynamic.md`** (agent-maintained): concise, verified cross-session operational calibrations promoted during scheduled offline consolidation (`dreaming`), split into work calibrations (shared with subagents) and interaction calibrations (main session only).

The synthesis script ([`examples/sync-prompt.sh`](../examples/sync-prompt.sh)) merges both sources into `AGENTS.md` atomically and idempotently (preserving file `mtime` when unchanged). Synthesis runs **only at new session start or idle session-rotation/compaction boundaries** when no subagents are actively working (idle `waiting` workers do not block synthesis). Keeping `AGENTS.md` byte-for-byte stable across active turns preserves model prefix prompt caching.

### Rule placement axiom

Prevent prompt bloat by placing every rule in the single layer that owns it:

- **Deterministic bugs belong in code and unit tests**: never pile prompt-level reminders on top of defects that a parser, validator, or bridge check can enforce deterministically. When a code fix lands, delete the obsolete prompt crutch immediately.
- **`prompt/system-dynamic.md` is strictly cross-domain**: keep only rules that genuinely apply on every turn across all domains.
- **Domain procedures live in `skills/<name>/SKILL.md`**: cite the owning skill with a single-line pointer rather than copying rules across files.
- **Mutable project and person state lives in L2 `memory.sqlite`**: overwrite stale facts in place and refresh entity summaries immediately when decisions change.

## Core workspace files

The Markdown layer converges on three core artifacts without parallel shadow status files (`DECISIONS.md`, `status.md`, `notes-copy.md`):

1. **`AGENTS.md` (synthesized constitution)**: Loaded on every turn and kept concise. Holds safety boundaries, workspace wiring, and user-defined working principles.
2. **`pulse.md` (active task ledger)**: Read on demand during scheduled wakeups, task planning, or turn wrap-up rather than injected on every turn (see [Layer 2](02-active-pulse.md)).
3. **`skills/<name>/SKILL.md` (on-demand domain manuals)**: Only each skill's `name`, path, and short trigger `description` appear in the boot index; the full file is loaded when triggered. Entry `SKILL.md` files hold triggers, core procedures, and constraints; large tables, historical archives, and catalogs belong in sibling `references/*.md` files.

```yaml
---
name: finance-review
description: Use when reviewing monthly budgets, recurring subscriptions, or expense logs.
---
# Finance review

## Reference index
- Expense catalog: `references/accounts.md`

## Source of truth
- `data/expenses.csv`

## Procedure
1. ...
```

### Project `FEATURE_MAP.md`

Each active code repository may maintain a root `FEATURE_MAP.md` scoped strictly to **code structure, module boundaries, and entry-point invariants**. Place a single-line pointer at the top referencing the L2 entity (for example, `Decisions & live state: memory(entity: "my-project")`) so architectural facts stay in one place.

## Tiered memory and scheduled offline consolidation

Plain Markdown suffices for simple single-project setups. Once an agent coordinates multiple long-running projects and daily conversations, structured memory (`memory.sqlite`, WAL mode) adds verifiable recall across three tiers:

| Tier | Backing store | What lives here | Read / write contract |
| :--- | :--- | :--- | :--- |
| **L1 · Raw events** | `memory.sqlite` (event log) | Verbatim user messages and inbound events with monotonic sequence numbers (`event_seq`), sealed into windows | Append-only during live turns; indexed locally with FTS5 + optional lightweight embeddings for strictly read-only hybrid search |
| **L2 · Entity state** | `memory.sqlite` + single-writer `memory` interface | Structured entity facts, decisions (`pinned=0` evolvable vs. `pinned=1` locked constraints), preferences, status snapshots, `pending` confirmations, and `entity_aliases` | Side-effect-free reads (`query_only = ON`); writes pass through a 6-gate single-writer daemon enforcing L1 evidence links (`[s<seq>]`) and monotonic `last_evidence_seq` watermarks |
| **L3 · Markdown docs** | `AGENTS.md`, `pulse.md`, `skills/`, `diary/`, `FEATURE_MAP.md` | Always-on boundaries, active schedule, domain procedures, daily logs, and code maps | Human-readable, git-friendly single sources of truth |

```mermaid
flowchart LR
    U["User messages & events"] -->|"append L1 + seal windows"| L1["L1 · Raw event stream (memory.sqlite)"]
    U -->|"live decision override"| L2["L2 · Entity state & L0 cards (6-gate single-writer)"]
    L1 -->|"full-drain offline micro-batch dreaming"| L2
    L2 -->|"epoch-scoped inject_marks + dirty-change cards"| S["Session / turn boundary"]
    P["prompt/system-{static,dynamic}.md"] -->|"sync-prompt.sh at boundary"| A["AGENTS.md"]
    A --> S
    M["pulse.md & skills/"] -->|"on-demand read"| S
    S -->|"appends"| D["diary/YYYY-MM-DD.md"]
    D --> DR["Scheduled offline dreaming"]
    L1 -.->|"unconsolidated windows"| DR
    DR -->|"verified calibrations & cleanup"| P
    DR --> M
```

### Online turn-time path

- **Raw capture and direct search**: Inbound messages append to L1 with local FTS5 (and optional embedding) indexing so recent and historical conversations remain directly queryable without ever mutating the DB during reads.
- **Immediate decision override**: Whenever the user explicitly makes, revises, or reverses a decision during a live turn, the coordinator writes the updated state directly to L2 through the single-writer interface (unpinning superseded locks and refreshing the entity's top-level summary so stale claims never leak into future turns).
- **Epoch-scoped `inject_marks` and progressive entity cards**: At session start or turn invocation, the hook matches mentioned entities (plus `entity_aliases` and explicit `entity:` tags in worker briefs) and injects compact Entity Cards only when matched and not yet injected in the current compaction epoch (`0` bytes when unmatched or unchanged). On compaction or session rotation, `inject_marks` reset for the new epoch and inject a compact overview of recently active entities (e.g., last 14 days).
- **Entity Card V2 dirty-change banner**: Each entity tracks `summary_uptodate_op_id`. When daytime live L2 overrides occur after the last L0 summary refresh (`latest_op_id > summary_uptodate_op_id`), the rendered card automatically prepends a compact dirty-changes banner alongside the L0 summary, top active slots, and a compact 24-hour unconsolidated user-quote excerpt. Dormant entities consume zero tokens until explicitly referenced.

### Scheduled offline consolidation (`dreaming`)

Batch L1-to-L2 consolidation runs on a quiet-hours schedule (such as daily at 04:00) using the workspace's primary agent runtime, with optional lightweight daytime idle micro-batching (L1-to-L2 only, no doc edits) if high-signal unconsolidated windows accumulate during heavy days:

1. **Full-drain chronological micro-batches (`window_id ASC`)**: Rather than dropping old windows after a fixed horizon, unconsolidated high-signal L1 windows are packed chronologically into bounded micro-batches (for example, `<= 96 KiB` / `<= 50` windows of dialogue with 100% verbatim owner messages and head/tail truncation on long assistant replies, decoupled from a separate `<= 32 KiB` involved-entity L2 snapshot budget) and drained cleanly until the day's backlog reaches zero.
2. **Zero-token noise and noop pre-filtering**: Windows containing zero owner messages are marked `consolidated_noop` deterministically; low-signal noise or already-covered history is marked `consolidated_skipped` at zero token cost without ever deleting raw L1 `events`.
3. **Six-gate single-writer commit**: Every L2 mutation batch passes through six deterministic gates:
   1. Entity existence / canonical alias resolution and UTF-8 integrity validation;
   2. Source-window L1 evidence verification (`[s<seq>]` must genuinely exist);
   3. Non-owner decision downgrade (decisions attributed to non-owner sources downgrade to ordinary `fact`);
   4. `pinned=1` protection (conflicts with locked constraints redirect to `pending` unless explicitly overridden by the owner);
   5. Atomic `fact_ops` audit logging and marking processed windows `consolidated`;
   6. Monotonic `last_evidence_seq` anti-regression lock (older backlog writes whose evidence precedes a newer confirmed state are archived as `superseded` rather than clobbering current truth).
4. **Deterministic pure-function L0 summaries**: Each affected entity's top-level L0 summary is regenerated deterministically from active L2 slots (zero extra LLM cost), advancing `summary_uptodate_op_id` and archiving expired temporary `status` records.
5. **Prompt calibration and workspace sweep**: Only when genuine evolution signals exist (or on a weekly cadence), inspect `prompt/system-dynamic.md`, recently modified skills, `pulse.md`, and `diary/` entries to lift general axioms, delete obsolete crutches, replace cross-file duplicates with single-line pointers, prune expired scratch files, and batch ambiguous `pending` items into a short daytime approval digest.

The offline pass is idempotent. See [`templates/dreaming.md`](../templates/dreaming.md) for the checklist.

## Diary

Each day gets `diary/YYYY-MM-DD.md` with brief timestamped entries recording actions, outcomes, and open loops — never raw tool dumps or full transcripts.

```markdown
# 2026-04-12

## 09:15 Morning check
- Calendar has two meetings today (14:00 design review, 16:30 dentist).
- Staging TLS certificate expires soon. Added a follow-up in `pulse.md`.

## 18:40 Backup audit
- Weekly off-site backup finished, 42.3 GB, no errors.
- Decision recorded in L2: 14-day retention to stay within storage tier.
```

## Isolated plain-text snapshots and offline rescue card

### Isolated snapshot repository (`brain-snapshots/`)

Rather than running `git init` directly in a root directory that holds credentials or live SQLite binaries, sync an explicit allowlist of plain-text workspace files into a dedicated `brain-snapshots/` Git repository:

- `AGENTS.md` (read-only mirror), `prompt/`, `pulse.md`, `skills/*/SKILL.md`, `skills/*/references/*.md`, `diary/*.md`, job configs (skipping nested `.git` and `.trash`), empirical model ledgers, and a deterministic `id ASC` JSONL export of L2 facts (`l2-facts-dump.jsonl`).
- Physically exclude `secrets/`, `.sqlite` databases, caches, and binary media.

### Three-tier offline rescue card (`RESCUE.md`)

Keep a single-page `RESCUE.md` (printable or synced off-machine) covering three recovery levels:

1. **Service recovery**: restart the local bridge, CLI session supervisor, scheduler watchdog, and agent session on the same host.
2. **CLI takeover**: point any alternate coding CLI at `prompt/system-{static,dynamic}.md`, `pulse.md`, `skills/`, `memory.sqlite` (or `l2-facts-dump.jsonl`), and the standalone chat bridge CLI.
3. **Bare-metal restore**: restore the latest backup onto a replacement machine, copy consistent hot backups of SQLite databases before booting services, re-register OS timers, and start the runtime.
