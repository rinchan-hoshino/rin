# Layer 4: Local dashboard

Goal: provide focused localhost web views for durable artifacts, live zero-check-in runtime observability, and visual tools that read poorly in chat, without building a parallel chat client or duplicating workspace state into a separate backend database.

## The boundary

A personal agent workspace works best with a clear separation between chat and web views:

> Conversation, quick commands, and approvals stay in chat (Layer 3). The local dashboard displays durable artifacts, live runtime state, and purpose-built visual tools.

Good fits:

- **Live Mind / Now workbench**: real-time main-session turn state, active subagent cards, structured inbound event feed, schedule status, and dual-window quota curves read directly from transcripts, runtime DBs, and workspace files with zero manual check-in.
- **Diary and read-only memory workbench**: calendar-indexed reading view over `diary/YYYY-MM-DD.md` plus a read-only browser over `memory.sqlite` (`query_only = ON`) showing L2 entity cards, recent audit ops, normalized L1 window stages, sealed backlog, and stale L0 summary counts.
- **Long-form artifacts**: daily briefings, research reports, visual diffs, and generated documents.
- **Domain-specific visual tools**: custom interactive utilities tailored to the user's own workflows.

Poor fits:

- **A duplicate chat box**: maintaining a second conversation history alongside your primary chat client splits context.
- **An approval inbox**: quick confirmations belong in chat rather than behind an extra browser tab.
- **A parallel backend database**: copying Markdown, billing exports, or `memory.sqlite` state into a separate web-app database or local shadow ledger introduces synchronization drift.

## Files, transcripts, and local SQLite are the source of truth

```mermaid
flowchart TB
    W["Workspace files<br/>Markdown, transcripts & local SQLite"]
    A["Agent, layers 1 to 3"]
    S["Local web server<br/>localhost only"]
    B["Browser"]
    A <-->|"file I/O"| W
    W -->|"read (query_only)"| S
    S -->|"atomic small write-backs"| W
    S <--> B
```

1. **Direct file reads**: Articles, briefings, diaries, and notes remain plain Markdown files on disk; the dashboard reads them directly.
2. **Read-only SQLite and transcript caches**: Query `memory.sqlite` and runtime summary databases in strict read-only mode (`PRAGMA query_only = ON`). Reuse incremental transcript usage caches across widgets so hourly usage charts and status banners perform zero redundant disk scans.
3. **Frontend stack is user choice**: Choose whatever rendering approach fits your local toolchain — server-rendered HTML, a lightweight static bundle, or a modern SPA — as long as workspace files and local SQLite remain the single source of truth.

## Live Mind / Now workbench patterns

Four concrete UI/API patterns keep a high-frequency operational view crisp and low-overhead:

1. **Zero-bloat polling + on-demand detail endpoint**: Keep the fast polling endpoint (`GET /api/now`, e.g., every 4 seconds) compact by sending truncated previews plus lightweight boolean truncation flags (`truncated`, omitted when false) instead of megabytes of raw tool output. Expose a read-only `GET /api/mind/detail?kind=worker|step|inbound&...` endpoint with strict parameter allowlists (never raw filesystem paths), streaming transcript fallback, byte caps, and an LRU cache to load full tool details, worker briefs, or long messages only when the user clicks to expand.
2. **Unified progressive disclosure primitive**: Use one shared disclosure hook/component across turns, inbound messages, and worker cards: show an expand pill only when content is genuinely truncated (zero dead buttons on complete items), key state by stable non-index IDs, and apply stale-while-revalidate updates so periodic polling never flickers or collapses expanded panels.
3. **Structured inbound feed and 4-layer worker cards**: Render coalesced multi-message inbound bursts cleanly as structured sub-items, and display each active or recently settled subagent in a compact 4-layer card:
   - Role & runtime model badge;
   - Expandable task brief;
   - Expandable tool-call trail;
   - Step count, live context tokens, cache-hit percentage, elapsed duration, and expandable final report.
4. **Silent-sampled dual-window quota curves and single-source billing**: Sample quota usage silently in the background (no intrusive nag banners on the page; alert only on hard threshold breaches). Plot multi-pool / dual-window curves (for example, weekly quota vs. rolling 5-hour window, with a linear pace reference line, reset markers, and hover drill-down by model family and top tasks). Pull cloud/API credit balances directly from official upstream billing exports rather than writing redundant local ledger files.

## Operational contract

| Property | Requirement |
| :--- | :--- |
| Bind address | `localhost` by default; remote access requires an explicit authenticated private tunnel or LAN allowlist |
| Data source | Local Markdown, live runtime transcripts, and read-only SQLite files under the workspace root |
| Process model | Single local service managed by `launchd`/`systemd` or started on demand |
| Fault isolation | If the dashboard is stopped, Layers 1 to 3 continue operating normally |
| Write-backs | Atomic temp-file + `rename` writes with strict path containment so the agent observes consistent state on its next turn |

## Example route layout

```text
GET  /                   workspace overview and schedule status
GET  /mind               live Mind / Now workbench (turn microscope, workers, quota charts, docs, memory)
GET  /api/now            compact live telemetry snapshot (with lightweight truncation flags)
GET  /api/mind/detail    strict-allowlisted on-demand full detail loader (worker / step / inbound)
GET  /api/memory         read-only Memory v2 browser (entity cards, recent ops, window backlog & stages)
GET  /diary/YYYY-MM-DD   diary archive
GET  /artifacts/*        rendered long-form briefings, reports, and diffs
GET  /tools/*            optional custom domain views chosen by the user
```

Because every view sits directly on local files and read-only queries, views can be added, redesigned, or deleted independently without touching the core agent runtime.
