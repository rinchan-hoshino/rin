# Layer 1: Brain and memory

Goal: a durable identity and long-term memory architecture that stays verifiable, compact, and prefix-cache friendly across months of continuous operation.

## Static/dynamic prompt synthesis at session boundaries

The root instruction file (`AGENTS.md`, or a symlink to the filename expected by the local coding CLI) is a synthesized artifact produced from two source files:

1. **`prompt/system-static.md`** (user-owned): timeless rules, safety boundaries, architectural wiring, and optional persona slots. The agent reads it and never edits it automatically.
2. **`prompt/system-dynamic.md`** (agent-maintained): concise, verified cross-session operational calibrations promoted during scheduled offline consolidation (`dreaming`), split into work calibrations (shared with subagents) and interaction calibrations (main session only).

The synthesis script ([`examples/sync-prompt.sh`](../examples/sync-prompt.sh)) merges both sources into `AGENTS.md` atomically and idempotently (preserving file `mtime` when unchanged). Synthesis runs **only at new session start or idle session-rotation/compaction boundaries** when no subagents are active. Keeping `AGENTS.md` byte-for-byte stable across active turns preserves model prefix prompt caching.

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

Plain Markdown suffices for simple single-project setups. Once an agent coordinates multiple long-running projects and daily conversations, structured memory (`memory.sqlite`) adds verifiable recall across three tiers:

| Tier | Backing store | What lives here | Read / write contract |
| :--- | :--- | :--- | :--- |
| **L1 · Raw events** | `memory.sqlite` (event log) | Verbatim user messages and inbound events with monotonic sequence numbers (`event_seq`) | Append-only during live turns; indexed locally for direct search |
| **L2 · Entity state** | `memory.sqlite` + single-writer `memory` interface | Structured entity facts, decisions (`pinned=0` evolvable vs. `pinned=1` locked constraints), preferences, status snapshots, and `pending` confirmations | Side-effect-free reads; writes go through a single-writer gate enforcing L1 evidence links (`[s<seq>]`) and monotonic `event_seq` watermarks |
| **L3 · Markdown docs** | `AGENTS.md`, `pulse.md`, `skills/`, `diary/`, `FEATURE_MAP.md` | Always-on boundaries, active schedule, domain procedures, daily logs, and code maps | Human-readable, git-friendly single sources of truth |

```mermaid
flowchart LR
    U["User messages & events"] -->|"append L1"| L1["L1 · Raw event stream (memory.sqlite)"]
    U -->|"live decision override"| L2["L2 · Entity state & L0 cards (single-writer gate)"]
    L1 -->|"scheduled offline consolidation (dual-lane cursor)"| L2
    L2 -->|"active-window cards + recent unmerged excerpts"| S["Session boundary"]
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

- **Raw capture and direct search**: Inbound messages append to L1 with local search indexing so recent conversation remains directly queryable.
- **Immediate decision override**: Whenever the user explicitly makes, revises, or reverses a decision during a live turn, the coordinator writes the updated state directly to L2 through the single-writer interface (unpinning superseded locks if needed).
- **Progressive context at session boundaries**: At session start or rotation boundaries, the runtime loads active entity cards (for example, entities active within the last 14 days) alongside a compact excerpt of recent unconsolidated user messages (for example, within the last 24 hours). Dormant entities consume zero tokens until explicitly queried.

### Scheduled offline consolidation (`dreaming`)

Batch L1-to-L2 consolidation runs on a quiet-hours schedule (such as daily at 04:00) using the workspace's primary agent runtime:

1. **Dual-lane cursor queue (priority + backlog)**: Unconsolidated L1 windows are drained through two lanes — a recent-priority lane (for example, 70% of batch capacity for the last 24 hours) and a historical FIFO backlog lane (for example, 30% for older windows). Downtime or traffic spikes catch up smoothly in order without dropping older history.
2. **Single-writer gate and monotonic `event_seq` watermark**: Every L2 mutation must cite its source L1 event sequence (`[s<seq>]`). The single-writer interface rejects stale backlog writes whose `event_seq` precedes a newer confirmed state, routes conflicts with `pinned=1` hard constraints into `pending` for human confirmation, validates UTF-8 integrity, and archives expired temporary `status` records.
3. **Deterministic L0 summaries and progressive entity cards**: Each entity's compact top-level L0 summary is regenerated by a deterministic pure function directly from active L2 slots. Sessions load either the compact summary or the full entity state card depending on relevance.
4. **Prompt calibration and workspace sweep**: A read-only review inspects `prompt/system-dynamic.md`, recently modified skills, `pulse.md`, and `diary/` entries to consolidate cross-domain calibrations, replace duplicated rules with single-line pointers, prune expired scratch files, and batch any ambiguous `pending` items into a short daytime approval digest.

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

- `AGENTS.md` (read-only mirror), `prompt/`, `pulse.md`, `skills/*/SKILL.md`, `skills/*/references/*.md`, `diary/*.md`, job configs, and a deterministic `id ASC` JSONL export of L2 facts (`l2-facts-dump.jsonl`).
- Physically exclude `secrets/`, `.sqlite` databases, caches, and binary media.

### Three-tier offline rescue card (`RESCUE.md`)

Keep a single-page `RESCUE.md` (printable or synced off-machine) covering three recovery levels:

1. **Service recovery**: restart the local bridge, scheduler watchdog, and agent session on the same host.
2. **CLI takeover**: point any alternate coding CLI at `prompt/system-{static,dynamic}.md`, `pulse.md`, `skills/`, `memory.sqlite` (or `l2-facts-dump.jsonl`), and the standalone chat bridge CLI.
3. **Bare-metal restore**: restore the latest backup onto a replacement machine, copy consistent hot backups of SQLite databases before booting services, re-register OS timers, and start the runtime.
