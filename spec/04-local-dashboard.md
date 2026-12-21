# Layer 4: Local dashboard

Goal: a few fast local web views for things that are awkward in chat, without building a second chat client or moving data into a backend.

## The boundary

Every personal agent project is tempted to grow a control-center web app with a chat box, an approval queue, a log viewer and settings forms. Don't. One rule:

> Conversation, quick commands and approvals stay in chat (Layer 3). The dashboard only shows durable artifacts and small visual tools.

Good fits:

- A daily digest: news, filtered feeds, reading lists.
- Study tools: flashcards, quizzes, a progress heatmap.
- A diary and report archive with a calendar over `diary/YYYY-MM-DD.md`.
- Tables and galleries: inventory, subscriptions, checklists.

Poor fits:

- A chat box. You already have a chat app on your phone, and a second history is one more thing to maintain.
- An approval inbox. Approving is one tap in chat. Opening a browser tab for it breaks the flow.
- Copies of file data in a separate database that can drift from the files.

## Files are the source of truth

```mermaid
flowchart TB
    W["Workspace files<br/>Markdown and optional SQLite"]
    A["Agent, layers 1 to 3"]
    S["Local web server<br/>localhost only"]
    B["Browser"]
    A <-->|"file I/O"| W
    W -->|"read"| S
    S -->|"small write-backs"| W
    S <--> B
```

1. Articles, digests, diaries and notes are `.md` files with minimal frontmatter.
2. Use a SQLite file only when you need real queries or frequent small writes, such as spaced-repetition intervals or an inventory with dimensions and tags.
3. Avoid a build step. Server-rendered HTML with a bit of plain CSS and JS starts instantly and has no dependency tree to rot.

## Contract

| Property | Requirement |
| :--- | :--- |
| Bind address | `localhost` by default. Exposing it needs an explicit private tunnel with auth |
| Data | Local files under the workspace root |
| Process | One small process under `launchd` or `systemd`, or started on demand |
| If it's down | Layers 1 to 3 keep working |
| Write-backs | Atomic, so the agent sees the new state on its next turn |

## A flat route map

```text
GET  /                   today's digest card and links
GET  /digest/YYYY-MM-DD  rendered daily digest
GET  /diary/YYYY-MM-DD   diary viewer with calendar sidebar
GET  /study              flashcards
POST /study/grade        write a review result to SQLite or JSON
GET  /inventory          filterable table
```

Your coding CLI can build each view in an afternoon, and you can delete one just as easily when you stop using it.
