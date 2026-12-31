# 07 · Optional Dedicated Clients

## Problem

Third-party messaging apps (Module 06) provide convenient everyday chat across phones and laptops, yet they remain constrained by chat-bubble UX:

- Reading long-form reports, architecture diagrams, or generated HTML/media artifacts inside a narrow chat thread is clumsy;
- Inspecting or curating structured L2 memory cards, L1 provenance logs, `pulse.md`, and `jobs/` triggers over chat commands is tedious;
- Always-available desktop or mobile voice companions benefit from low-latency event streaming without routing audio transcripts through a third-party chat cloud.

At the same time, building a custom web UI or companion app introduces a classic architectural trap: giving the client its own database creates a **split source of truth** that rapidly drifts out of sync with the agent's real workspace files.

Module 07 exposes a small **local HTTP + Server-Sent Events (SSE) interface** from the host/bridge layer so optional dedicated clients can attach cleanly while reading and writing the **single canonical local state**.

---

## Architecture Overview

```mermaid
flowchart TB
    subgraph Clients["Optional Dedicated Clients"]
        WEB["Local Web Panel (Artifacts, Memory, Triggers)"]
        COMP["Desktop / Mobile Voice & Chat Companion"]
    end

    API["Local HTTP + SSE Interface (Host / Bridge)"]

    subgraph Truth["Single Local Source of Truth"]
        Q["Unified Event Queue (01)"]
        MEM["L1 / L2 Memory & diary/ (02)"]
        JOBS["jobs/ & pulse.md (03, 04)"]
        ART["Workspace Artifacts & Files"]
    end

    Clients <-->|"REST + SSE (loopback / private tunnel)"| API
    API <--> Q
    API <--> MEM
    API <--> JOBS
    API <--> ART
```

---

## 1. The Single-Source-of-Truth Invariant

Dedicated clients obey three structural rules:

1. **Zero Parallel State**: Clients never store shadow copies of conversation truth, memory cards, schedules, or trigger configurations. Every read reflects the live workspace files and SQLite tables; every mutation writes through the same atomic interfaces used by the agent.
2. **Strictly Optional**: Starting, stopping, or completely omitting Module 07 clients has zero effect on the Persistent Host (01), Memory (02), Triggers (03), Pulse (04), Senses (05), IM Bridge (06), or Subagents (08).
3. **Private Binding by Default**: The HTTP/SSE server binds to `127.0.0.1` by default. Remote access from a phone or laptop off-LAN connects over an authenticated private mesh/tunnel (such as WireGuard or Tailscale) plus bearer-token authentication.

---

## 2. Core HTTP + SSE Surface

Implementations keep the API compact, stateless, and resource-oriented:

### Live Runtime & Event Stream

| Endpoint | Method | Purpose |
| :--- | :---: | :--- |
| `/api/status` | `GET` | Current primary session state (`idle` / `running`), queue depth, connected nodes (Module 05), and active background subagents (Module 08). |
| `/api/events` | `GET` (SSE) | Real-time Server-Sent Events stream emitting turn lifecycle transitions, inbound/outbound messages, subagent completions, and node state changes. |

Example SSE frame:
```text
event: message.outbound
data: {"ts":"2026-05-01T14:30:12Z","route":"client:local:web","message_id":"msg_0192","text":"Staging verification passed."}
```

### Direct Client Interaction

| Endpoint | Method | Purpose |
| :--- | :---: | :--- |
| `/api/messages` | `GET` | Paginated message transcript for a `route` (`?route=client:local:web&limit=50&before=...`). |
| `/api/messages` | `POST` | Submit a user message, uploaded attachment, or voice transcript directly into the Unified Event Queue (`priority: 10`, `origin: "client:local:<client_id>"`). |

Because dedicated clients submit turns through standard `client:*` routes into Module 01 and read outbound responses via Module 06's delivery ledger and `/api/events`, conversations remain seamless even if the user starts a task in a mobile IM app and inspects the output on their desktop panel.

### Workspace, Memory, Trigger & Artifact Inspection

| Endpoint | Method | Purpose |
| :--- | :---: | :--- |
| `/api/memory/cards` | `GET` | List or filter L2 current-state cards by `kind`, tag, or search query. |
| `/api/memory/cards/:id` | `GET` / `PUT` | Inspect an L2 card alongside its linked L1 `provenance` excerpts, or apply a direct human edit in place. |
| `/api/memory/l1` | `GET` | Full-text search across the immutable L1 event stream (`?q=...&limit=...`). |
| `/api/jobs` | `GET` | List active triggers from `jobs/<id>/job.json`, their latest `state/jobs/<id>.json` cursor, and recent `.trash/` runs. |
| `/api/jobs/:id` | `PATCH` | Toggle `enabled: true|false` or edit schedule parameters directly on `jobs/<id>/job.json`. |
| `/api/pulse` | `GET` / `PUT` | Read or edit `pulse.md` (`Follow-ups` and `Patrols`) and inspect `diary/YYYY-MM-DD.md` entries. |
| `/api/artifacts/*` | `GET` | Serve generated Markdown reports, charts, images, and static workspace artifacts cleanly with proper `Content-Type` headers. |

---

## 3. Common Dedicated Client Form Factors

Because the HTTP + SSE boundary is plain JSON over standard web protocols, users can attach whichever lightweight client suits their workflow:

1. **Local Web Control & Artifact Panel**:
   A browser interface for reading rich Markdown/diagram deliverables, auditing L2 state cards and their L1 source quotes, browsing `diary/` logs, and toggling `jobs/` triggers visually.
2. **Ambient Desktop or Mobile Voice Companion**:
   A minimal native tray utility or mobile companion app that pairs a local audio/camera node (Module 05) with `/api/messages` and `/api/events`, providing low-latency hands-free voice interaction backed by the exact same workspace and memory.

---

## Minimal Implementation Checklist

- [ ] Loopback-bound (`127.0.0.1`) HTTP server with bearer-token authentication when exposed over a private network interface.
- [ ] `GET /api/status` and `GET /api/events` SSE stream tapping host turn state and outbound message delivery.
- [ ] `GET / POST /api/messages` enqueuing `client:*` turns directly into the Unified Event Queue (Module 01).
- [ ] Read/edit handlers for L1/L2 memory, `jobs/`, `pulse.md`, `diary/`, and workspace artifacts backed directly by canonical disk files and SQLite tables (zero shadow database).
