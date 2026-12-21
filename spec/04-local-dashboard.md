# Layer 4 · Local File-Driven Dashboard

> **Goal**: Provide clean, fast, local web views for artifacts that genuinely benefit from a graphical interface—without ever rebuilding a redundant chat client or locking your data into a proprietary backend.

---

## 1. The Core Product Boundary

Every personal agent project eventually faces the temptation to build a giant "Agent Control Center" web app with chat boxes, approval queues, log streamers, and settings forms. **Resist this.**

Layer 4 enforces one strict boundary:

> **Conversations, quick commands, and approvals stay in IM (Layer 3).**
> **The local dashboard only hosts persistent artifacts and visual micro-tools that are awkward in plain chat.**

### What Belongs in the Dashboard
- **Daily Curated Digest**: Morning news briefs, filtered RSS/reading lists, clean typography and links.
- **Spaced-Repetition & Study Tools**: Interactive flashcards, quiz decks, progress heatmaps.
- **Diary & Artifact Archive**: Calendar navigation over `diary/YYYY-MM-DD.md`, searchable long-form reports.
- **Structured Inventory & Status Views**: Home/gear inventory tables, photo galleries, subscription calendars, visual checklists.

### What Never Belongs in the Dashboard (Anti-Patterns)
- **Redundant Chat Box**: You already have Telegram/Discord/Slack on your phone and desktop. A second chat UI splits history and adds maintenance burden.
- **Approval Inbox**: Approving an action takes one tap in IM; forcing the user to open a browser tab breaks flow.
- **Duplicated Database State**: Never copy Markdown data into a separate cloud DB that drifts from the files on disk.

---

## 2. File-Driven Single Source of Truth

The dashboard is a **thin presentation layer** sitting directly on top of your local workspace files.

```mermaid
flowchart TB
    W["Local Workspace Files<br/>(Markdown + Optional SQLite)"]
    A["Agent (Layers 1–3)<br/>Reads & Writes Files"]
    S["Thin Local Web Server<br/>(localhost only)"]
    B["Browser Views<br/>(Digest / Flashcards / Archive / Inventory)"]

    A <-->|"Direct file I/O"| W
    W -->|"Read-mostly"| S
    S -->|"Explicit small write-backs<br/>(e.g. flashcard grade, checkbox)"| W
    S <--> B
```

### Storage Rules
1. **Markdown First**: Articles, digests, diaries, and notes are stored as plain `.md` files with minimal YAML frontmatter.
2. **Lightweight SQLite When Relational**: Only use a local `.sqlite` file when you genuinely need structured queries, indexing, or high-frequency small writes (e.g., spaced-repetition review intervals or an item inventory with dimensions/tags).
3. **Zero Build-Step Preference**: Prefer server-rendered HTML, lightweight static assets, or minimal vanilla JS/CSS so the dashboard starts in milliseconds and never suffers from `node_modules` rot.

---

## 3. Minimal Contract

| Property | Requirement |
| :--- | :--- |
| **Bind Address** | `localhost` only by default (never expose publicly without an explicit private tunnel/auth layer) |
| **Data Ownership** | 100% local files under `<WORKSPACE_ROOT>/` |
| **Startup** | Single lightweight process managed by OS service (`launchd` / `systemd`) or launched on demand |
| **Failure Mode** | If the dashboard is stopped, Layers 1–3 continue working at 100% capacity |
| **Write-Back Safety** | Any UI write-back (checking off an item, grading a flashcard) writes atomically to disk so the agent sees the updated truth on its next turn |

---

## 4. Suggested Minimal Route Map

Keep the URL surface flat and predictable:

```text
GET  /                  -> Home overview (today's digest card + quick links)
GET  /digest/YYYY-MM-DD -> Rendered daily digest Markdown
GET  /diary/YYYY-MM-DD  -> Diary archive viewer with calendar sidebar
GET  /study             -> Interactive flashcard / review micro-tool
POST /study/grade       -> Writes review result directly to local SQLite/JSON
GET  /inventory         -> Filterable table/grid backed by local SQLite or YAML
```

Each view can be built independently by your Coding CLI in an afternoon—and deleted just as easily if you stop using it.
