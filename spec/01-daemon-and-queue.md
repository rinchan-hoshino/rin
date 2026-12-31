# 01 · Persistent Host & Unified Event Queue

## Problem

A standard coding CLI follows a transient request-response lifecycle: it reads one prompt from a terminal, runs a loop of tool calls, prints an answer, and exits — or blocks waiting exclusively for interactive standard input.

An autonomous agent operating 24/7 faces a fundamentally different workload. Chat messages, scheduled conditional triggers, voice transcripts, device state transitions, and background subagent results arrive asynchronously at unpredictable times. Spawning independent CLI processes for every incoming signal causes concurrent writes to workspace files, split conversational context, and race conditions across tools.

Module 01 wraps any local coding CLI in a lightweight **Persistent Host** paired with a **Unified Event Queue**. Every external signal funnels into a single serialized turn stream driving one stateful primary session.

---

## Architecture Overview

```mermaid
flowchart LR
    IM["IM Bridge (06)"] --> Q["Unified Event Queue"]
    TR["Trigger Engine (03)"] --> Q
    ND["Device Nodes (05)"] --> Q
    CL["Local Clients (07)"] --> Q
    SA["Subagent Receipts (08)"] --> Q

    Q -->|"pop next batch at turn boundary"| H["Persistent Host Supervisor"]
    H <-->|"turn input / completion"| CLI["Primary Coding CLI Session"]
    H -->|"idle boundary only"| ROT["Compaction & Window Handoff"]
```

---

## 1. Persistent Host Supervisor

The host is a small local daemon (managed by `launchd`, `systemd`, or a process supervisor) responsible for three invariants:

1. **Single Primary Session**: At most one primary conversational CLI turn executes against the workspace at any instant.
2. **Adapter Neutrality**: The host drives the underlying coding CLI through its supported programmatic interface — stdio JSON-RPC, local HTTP/IPC server mode, or resumable session-ID invocation (`--resume <session_id>`). Switching CLIs requires swapping only the thin session driver, leaving memory, triggers, nodes, and bridges untouched.
3. **Crash Recovery**: If the CLI process exits unexpectedly mid-turn, the host marks the in-flight queue item for retry (up to a bounded `max_attempts`), respawns or resumes the session, and continues draining the queue.

---

## 2. Unified Inbound Event Queue

All asynchronous producers submit events to a single durable local queue (typically a WAL-mode SQLite table `state/queue.db` or an atomic directory spool `state/queue/`).

### Canonical Queue Envelope

```json
{
  "id": "evt_20260501_140002_8f3a",
  "ts": "2026-05-01T14:00:02Z",
  "source": "im",
  "priority": 10,
  "origin": "telegram:dm:104928",
  "coalesce_key": "im:telegram:dm:104928",
  "payload": {
    "text": "Did the staging migration finish?",
    "sender": { "id": "104928", "name": "Alex", "trust": "owner" }
  }
}
```

| Field | Type | Description |
| :--- | :--- | :--- |
| `id` | `string` | Globally unique, lexicographically sortable event identifier. |
| `ts` | `string` | ISO-8601 UTC creation timestamp. |
| `source` | `string` | Producer subsystem: `"im"`, `"trigger"`, `"node"`, `"client"`, or `"subagent"`. |
| `priority` | `integer` | Dispatch ordering at turn boundaries (lower value = higher priority). |
| `origin` | `string` | Canonical route, job ID, node ID, or task ID that emitted the event. |
| `coalesce_key` | `string \| null` | Optional key used to merge or supersede queued items before dispatch. |
| `payload` | `object` | Source-specific body delivered to the primary session. |

### Priority Tiers & Turn Serialization

While the primary CLI session is actively executing a turn, incoming events accumulate in the queue without interrupting running tool calls. As soon as the current turn completes, the host selects the next dispatch unit by `(priority ASC, ts ASC)`:

| Priority | Typical Sources | Rationale |
| :--- | :--- | :--- |
| `10` (Interactive) | Direct user chat (`im`), live voice utterance (`node`), local UI message (`client`) | Human conversation always steps ahead of queued background maintenance at the next turn boundary. |
| `20` (Callback) | Background worker completion (`subagent`) | Delivers delegated results promptly so the primary session can synthesize and reply. |
| `30` (Routine) | Scheduled jobs (`trigger`), ambient sensor updates (`node`) | Processed cleanly once interactive traffic is clear. |

### Pre-Dispatch Coalescing

Two coalescing strategies keep rapid event bursts from spawning redundant turns:

- **Append-Batching** (common for `im` bursts): Rapid consecutive messages sharing the same `coalesce_key` (e.g., three short chat lines sent within a few seconds while the session is busy) are bundled into one turn payload in chronological order.
- **Latest-Wins Replacement** (common for `node` telemetry or status triggers): If an unread queued event already carries the same `coalesce_key` in `replace` mode, the newer snapshot updates the queued item in place so the model sees current reality rather than stale intermediate readings.

---

## 3. Idle-Boundary Context Compaction & Window Handoff

A session that runs for days eventually fills its effective context window. The host manages context growth strictly at **idle boundaries** — moments when no turn is executing, the inbound queue is empty (or paused between turns), and no synchronous tool call is in flight.

### Lifecycle Thresholds

1. **Normal Operation**: Turns execute against the active CLI session, benefiting from full prefix prompt caching across consecutive turns.
2. **Idle Compaction**: When cumulative session context crosses a configured soft threshold and the queue becomes idle, the host invokes the CLI's built-in context compaction or summarization command before accepting the next routine turn.
3. **Seamless Window Rotation**: When a session exceeds its maximum window age or token ceiling — or when root instructions need refreshing — the host executes a clean window handoff:

```mermaid
sequenceDiagram
    participant Q as Event Queue
    participant H as Host Supervisor
    participant S1 as Old CLI Session
    participant S2 as New CLI Session

    Note over Q,S1: Turn finishes; queue paused at idle boundary
    H->>S1: Request structured handoff brief
    S1-->>H: Active topics, pending threads, uncommitted context
    H->>H: Run boundary tasks (e.g., sync-prompt.sh)
    H->>S1: Close and archive transcript to L1 log
    H->>S2: Spawn fresh session seeded with root prompt + handoff brief
    H->>Q: Resume queue dispatch into S2
```

### Handoff Brief Contents

The handoff brief passed into the incoming session window stays short (typically `< 1,500` tokens) and covers only transient continuity that has not yet been consolidated into long-term memory:

- **Active Conversation State**: Open user questions, recent commitments, and active `origin` routes.
- **In-Flight Background Work**: Running subagent `task_id`s or watched short-term operations.
- **Recent Decisions**: Any facts established in the closing window that offline dreaming (Module 02) has not yet merged into L2 state cards.

Because rotation occurs cleanly between queued events and carries forward open threads, the user experiences a single continuous companion across weeks of uptime without context exhaustion or degraded recall.

---

## Minimal Implementation Checklist

- [ ] Durable local queue (`SQLite` WAL table or atomic file spool) accepting JSON event envelopes.
- [ ] Single-consumer dispatch loop enforcing `(priority ASC, ts ASC)` ordering and pre-dispatch `coalesce_key` merging.
- [ ] CLI driver adapter supporting turn submission, completion detection, and crash retry.
- [ ] Idle-boundary detector triggering prompt synthesis, compaction, and seeded session rotation only between turns.
