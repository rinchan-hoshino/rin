# 02 · Layered Knowledge & Dreaming Memory

## Problem

Autonomous agents fail over multi-week horizons for two opposite reasons:

1. **Prompt Bloat & Cache Thrashing**: Stuffing every procedural manual, project history, and historical preference into the root system prompt consumes huge token budgets on every turn. Editing that root prompt mid-session invalidates LLM prefix caches.
2. **Append-Only Contradiction Stacking**: Naive memory systems keep appending isolated facts or vector chunks ("User deploys to Heroku" followed months later by "User migrated to Fly.io"). During retrieval, outdated and current entries surface side by side, forcing the model to guess which statement still holds.

Module 02 organizes agent knowledge into **four distinct tiers** and maintains long-term state through **offline Dreaming with in-place state overwrites**.

---

## Architecture Overview

```mermaid
flowchart TB
    subgraph Context["Active Turn Context"]
        ROOT["1. Lean Root Prompt (AGENTS.md)"]
        RECALL["Recalled L2 State Cards (topic-matched)"]
        SKILL["2. Loaded Domain Skill (skills/<domain>/SKILL.md)"]
    end

    subgraph Disk["Workspace & Memory Store"]
        STATIC["prompt/system-static.md"]
        DYN["prompt/system-dynamic.md"]
        DIARY["3. Daily Journal (diary/YYYY-MM-DD.md)"]
        L1["4a. L1 Immutable Raw Stream (events & transcripts)"]
        L2["4b. L2 Canonical State Cards (current truth)"]
    end

    STATIC & DYN -->|"sync-prompt.sh at idle boundary"| ROOT
    L2 -->|"on-demand recall by active topic"| RECALL
    L1 -->|"exact provenance lookup when needed"| Context
    Context -->|"append raw turns & events"| L1
    L1 -->|"Offline Dreaming (reconcile & overwrite in place)"| L2
    L1 -->|"summarize daily milestones"| DIARY
```

---

## 1. Lean Root Instructions & Boundary Synthesis

The root instruction file (`AGENTS.md`, symlinked to `CLAUDE.md`, `GEMINI.md`, or equivalent as required by the host CLI) stays deliberately small — ideally under 100 lines. It defines only:

- Core operating invariants and safety boundaries;
- Pointers to workspace directories (`skills/`, `diary/`, `pulse.md`, `jobs/`);
- User-defined persona and communication tone.

### Optional Static / Dynamic Split (`examples/sync-prompt.sh`)

To let the agent refine its own cross-session habits without risking edits to user-authored rules — and without breaking LLM prefix caching mid-session — workspaces may split the root prompt into two source files:

- `prompt/system-static.md`: Owned exclusively by the user. Contains permanent principles, trust boundaries, persona, and placeholder slots (`{{DYNAMIC_WORK_PRINCIPLES}}`, `{{DYNAMIC_INTERACTION}}`).
- `prompt/system-dynamic.md`: Maintained by the agent during scheduled maintenance. Holds concise, cross-domain operational calibrations verified across sessions.

`examples/sync-prompt.sh` merges the two files atomically into `AGENTS.md` (leaving `mtime` untouched when output bytes do not change). The host (Module 01) runs `sync-prompt.sh` **only at session start or idle window rotation boundaries**, keeping the system prompt prefix byte-identical across every turn of an active session.

---

## 2. On-Demand Domain Skills (`skills/<domain>/SKILL.md`)

Domain-specific procedures, tool invocations, API conventions, and checklists live outside the root prompt under `skills/<domain>/SKILL.md`:

```text
skills/
└── backup-audit/
    ├── SKILL.md            # Trigger condition, source of truth, step-by-step procedure
    ├── references/         # Optional lookup tables, schemas, or runbooks
    └── scripts/            # Optional deterministic helper scripts
```

Each `SKILL.md` starts with minimal YAML frontmatter (`name` and `description`). The session holds only the compact catalog of skill names and descriptions; the full `SKILL.md` body (and any sibling `references/` file) is read on demand only when a turn actually requires that domain.

---

## 3. Daily Chronological Journal (`diary/YYYY-MM-DD.md`)

`diary/YYYY-MM-DD.md` is a concise, human-readable Markdown log written throughout the day and finalized during nightly consolidation. It records:

- Completed tasks, deployments, and key decisions made that day;
- Autonomous pulse actions and notable external events;
- A brief summary of nightly dreaming updates.

The diary gives both the user and the agent an immediate chronological timeline ("What did we ship over the last three days?") without digging through raw machine transcripts.

---

## 4. Two-Tier Memory Store (L1 Stream + L2 Current-State Cards)

Structured long-term memory separates **immutable historical evidence (L1)** from **mutable current reality (L2)**.

### L1: Immutable Raw Event & Dialogue Stream

L1 is an append-only log (commonly an SQLite table backed by FTS5 full-text indexing, or indexed JSONL files) that records every conversational message, subagent receipt, and significant event in strict chronological order:

```sql
CREATE TABLE l1_events (
    seq         INTEGER PRIMARY KEY AUTOINCREMENT,
    ts          TEXT NOT NULL,          -- ISO-8601 UTC
    session_id  TEXT NOT NULL,
    origin      TEXT NOT NULL,          -- route, job id, or node id
    role        TEXT NOT NULL,          -- 'user' | 'assistant' | 'system'
    content     TEXT NOT NULL,
    consolidated INTEGER NOT NULL DEFAULT 0
);

CREATE VIRTUAL TABLE l1_events_fts USING fts5(content, content='l1_events', content_rowid='seq');
```

- **Invariants**: Rows in `l1_events` are never edited or overwritten once appended.
- **Role**: Provides exact keyword/phrase search, verbatim quote recovery, and verifiable provenance (`seq` IDs) for every higher-level memory entry.

### L2: Canonical Current-State Cards (Overwritten In Place)

L2 stores one structured **State Card** per tracked entity — a person, project, service, device, or recurring workflow (stored as SQLite rows or structured JSON/Markdown documents under `memory/cards/<entity_id>.json`):

```json
{
  "entity_id": "proj:billing-api",
  "kind": "project",
  "title": "Billing API Service",
  "aliases": ["billing", "payments-service"],
  "updated_at": "2026-05-01T04:02:11Z",
  "summary": "Go 1.23 service hosted on Fly.io (iad region) backed by Postgres 16.",
  "attributes": {
    "repo_path": "~/src/billing-api",
    "hosting": "Fly.io (iad)",
    "deploy_cmd": "fly deploy --config fly.prod.toml",
    "current_focus": "Migrating webhook signature verification to Ed25519"
  },
  "provenance": [1042, 1891, 2044]
}
```

- **In-Place Overwrite Principle**: L2 represents **what is true right now**, never a historical changelog. When the project moves from Heroku to Fly.io, `"hosting"` is overwritten directly with `"Fly.io (iad)"` and `"provenance"` updates to cite the L1 `seq` where the migration was confirmed. Contradictory historical patches never accumulate in L2; full history remains queryable in L1 whenever needed.

### Topic-Scoped Recall During Conversation

Instead of dumping all L2 cards into every prompt:

1. When an active conversation turn mentions an entity name, alias, route, or topic keyword (or when the agent invokes a `memory.recall(query)` tool), matching L2 state cards load into the turn context.
2. When deeper historical context or exact wording is required ("Why did we switch off Heroku in March?"), the agent queries L1 FTS (`memory.search_l1(query)`) to inspect the original verbatim turns.

---

## 5. Offline Dreaming (Memory Consolidation)

**Dreaming** is a scheduled offline consolidation job (typically triggered once per night during quiet hours via Module 03, using `templates/dreaming.md`):

1. **Read Unprocessed L1 Segment**: Fetch chronological `l1_events` rows where `consolidated = 0` in bounded batches, together with the existing L2 cards for entities referenced in those turns.
2. **Reconcile & Overwrite L2 In Place**:
   - Create new L2 cards for newly introduced durable projects, people, or systems.
   - Overwrite changed fields in existing L2 cards so every card stays self-consistent and contradiction-free.
   - Delete expired transient status fields (such as a temporary outage resolved earlier in the day).
   - Attach L1 `seq` provenance pointers to updated cards and advance `consolidated = 1` on processed L1 rows.
3. **Workspace Hygiene**: Append a brief summary to `diary/YYYY-MM-DD.md`, prune completed follow-ups in `pulse.md`, and optionally promote recurring cross-domain lessons into `prompt/system-dynamic.md` for the next idle session boundary.

---

## Minimal Implementation Checklist

- [ ] Concise root `AGENTS.md` (optionally synthesized from `prompt/system-static.md` + `prompt/system-dynamic.md` via `examples/sync-prompt.sh`).
- [ ] `skills/<domain>/SKILL.md` directory convention loaded on demand.
- [ ] `diary/YYYY-MM-DD.md` daily human-readable log.
- [ ] Append-only L1 raw event store with full-text search and `seq` provenance IDs.
- [ ] L2 entity state cards maintained by in-place overwrites during scheduled offline Dreaming (`templates/dreaming.md`).
