# Layer 4: Local dashboard

Goal: provide focused localhost web views for durable artifacts and visual tools that read poorly in chat, without building a parallel chat client or duplicating workspace state into a separate backend database.

## The boundary

A personal agent workspace works best with a clear separation between chat and web views:

> Conversation, quick commands, and approvals stay in chat (Layer 3). The local dashboard displays durable artifacts and purpose-built visual tools.

Good fits:

- **Overview and schedule status**: current operational state, recent runs, and upcoming dates read directly from workspace files.
- **Diary and memory archive**: calendar-indexed reading view over `diary/YYYY-MM-DD.md` and searchable read-only views of L2 entity cards.
- **Long-form artifacts**: daily briefings, research reports, visual diffs, and generated documents.
- **Domain-specific visual tools**: custom interactive utilities tailored to the user's own workflows.

Poor fits:

- **A duplicate chat box**: maintaining a second conversation history alongside your primary chat client splits context.
- **An approval inbox**: quick confirmations belong in chat rather than behind an extra browser tab.
- **A parallel backend database**: copying Markdown or `memory.sqlite` state into a separate web-app database introduces synchronization drift.

## Files and local SQLite are the source of truth

```mermaid
flowchart TB
    W["Workspace files<br/>Markdown and local SQLite"]
    A["Agent, layers 1 to 3"]
    S["Local web server<br/>localhost only"]
    B["Browser"]
    A <-->|"file I/O"| W
    W -->|"read"| S
    S -->|"atomic small write-backs"| W
    S <--> B
```

1. **Direct file reads**: Articles, briefings, diaries, and notes remain plain Markdown files on disk; the dashboard reads them directly.
2. **SQLite when structured queries help**: Use local SQLite databases when a view needs indexed filtering or frequent structured writes, keeping the same file accessible to both the agent and the web process.
3. **Frontend stack is user choice**: Choose whatever rendering approach fits your local toolchain — server-rendered HTML, a lightweight static bundle, or a modern SPA — as long as the workspace files and local SQLite remain the single source of truth.

## Operational contract

| Property | Requirement |
| :--- | :--- |
| Bind address | `localhost` by default; remote access requires an explicit authenticated private tunnel |
| Data source | Local Markdown and SQLite files under the workspace root |
| Process model | Single local service managed by `launchd`/`systemd` or started on demand |
| Fault isolation | If the dashboard is stopped, Layers 1 to 3 continue operating normally |
| Write-backs | Atomic writes so the agent observes consistent state on its next turn |

## Example route layout

```text
GET  /                   workspace overview and schedule status
GET  /diary/YYYY-MM-DD   diary archive and memory browser
GET  /artifacts/*        rendered long-form briefings, reports, and diffs
GET  /tools/*            optional custom domain views chosen by the user
```

Because every view sits directly on local files, views can be added, redesigned, or deleted independently without touching the core agent runtime.
