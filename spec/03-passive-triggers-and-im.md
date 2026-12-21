# Layer 3 · Passive Triggers & Thin IM Bridge

> **Goal**: React instantly to real-world changes and human messages without polling an LLM, while keeping chat integration thin, platform-agnostic, natural to read, and strictly privacy-isolated.

---

## 1. Zero-Token Edge Detection (`edge-watch`)

Instead of asking an LLM "did anything change?" every 10 minutes, Layer 3 pushes all polling and diffing down into **local, zero-dependency scripts** that run on the OS scheduler.

### Core Principle
- **No change -> exit `0` silently -> 0 tokens spent.**
- **Real state transition -> emit one structured event JSON -> wake the agent.**

```mermaid
flowchart LR
    S["External Source<br/>(HTTP / RSS / Git / File / Sensor)"] --> W["edge-watch Script<br/>(Local Stdlib, 0 Tokens)"]
    ST["state/<watcher>.json<br/>(Previous Snapshot)"] <--> W
    W -->|"Unchanged"| Z["Exit 0 (Silent, 0 Tokens)"]
    W -->|"State Transition"| Q["Event Queue / Wake Agent"]
```

### Reference Behavior
See [`examples/edge-watch.py`](../examples/edge-watch.py) for a complete, runnable pure-Python standard-library implementation.

---

## 2. One-Shot Conditional Triggers (`once: true`)

Many real-world waits are temporary:
- "Notify me when PR #412 finishes CI."
- "Tell me when the flight price drops below $300."
- "Alert me once the backup file appears on disk."

A recurring watcher for a one-time event causes nag spam if someone forgets to delete it. Layer 3 solves this with **`once: true` triggers**:

```json
{
  "id": "wait-ci-pr-412",
  "source": "command",
  "command": "gh pr checks 412 --json state",
  "condition": "all_settled",
  "once": true,
  "on_fire": {
    "emit_event": "ci.completed",
    "disarm": true
  }
}
```

### Lifecycle
1. Agent registers a trigger file in `triggers/<id>.json` with `"once": true`.
2. Local runner evaluates it periodically at 0 tokens.
3. The first time the condition transitions from `false` -> `true`, the runner emits the event **and immediately moves or deletes the trigger file** (auto-disarm).
4. It can never fire twice.

---

## 3. Thin IM Bridge (`peek / say / recall`)

Do not couple your agent's brain to a specific chat SDK (Telegram, Discord, Slack, Lark, etc.). Instead, isolate platform code inside a tiny adapter that exposes **only three primitives** to the agent:

| Primitive | Purpose | Typical Arguments |
| :--- | :--- | :--- |
| `peek` | Read recent message history from a channel/thread | `channel_id`, `limit` (default 10–20) |
| `say` | Send a message or reply to a target channel | `channel_id`, `text`, optional `reply_to`, optional `attachments` |
| `recall` | Delete or unsend a previously sent message | `channel_id`, `message_id` |

All inbound messages from any platform are normalized into a single JSON envelope before reaching the agent. Full JSON Schema and tool contracts are defined in [`examples/im-contract.md`](../examples/im-contract.md).

---

## 4. Human-Like Short-Bubble Splitting

Chat apps are not email clients. Dumping a 600-word wall of Markdown into a chat window feels robotic and exhausting to read.

### Delivery Rules
- **Lead with the point**: Put the answer or decision in the first bubble.
- **Natural short bubbles**: Split distinct thoughts into 2–4 short, crisp messages (1–3 sentences each) rather than one giant block.
- **No telegraph fragments**: Keep full, natural phrasing—short does not mean clipped or unreadable.
- **Keep long artifacts out of chat**: If a report exceeds ~20 lines, write it to a local file or Layer 4 dashboard view and send a concise summary + link in chat.

---

## 5. Channel Traffic-Light State Machine

In active IM workspaces, the bridge needs a lightweight way to track which channels need attention without burning LLM tokens on acknowledgments or status markers.

| Badge | State | Meaning | Bridge Behavior |
| :--- | :--- | :--- | :--- |
| `🔴` | **Needs Action** | Unhandled user request or unresolved alert | Queued for agent wakeup |
| `🟡` | **Deferred / Waiting** | Acknowledged; waiting on a subagent, timer, or user follow-up | Held silently; no immediate re-wake |
| *(none)* | **Clear / Read** | Conversation settled | Idle (0 tokens) |

### Zero-Token Marker Swallowing
If the user (or an admin) reacts with a pure status emoji (e.g., `✅` / `👍` / marking clear) or sends a configured mute/defer marker, the **bridge itself** updates the channel state (`🔴 -> none` or `🔴 -> 🟡`) and **swallows the event before it ever enters the LLM queue** (0 tokens).

```mermaid
stateDiagram-v2
    [*] --> Clear
    Clear --> Red: "Inbound message requiring response"
    Red --> Yellow: "Agent acknowledges & defers / subagent running"
    Red --> Clear: "Agent resolves OR user sends pure-ack marker (0 tokens)"
    Yellow --> Red: "User follows up OR subagent finishes"
    Yellow --> Clear: "User cancels / marks resolved (0 tokens)"
```

---

## 6. DM vs. Group Chat Privacy Isolation Red Line

When an agent has access to personal files, health notes, finances, or private preferences **and** participates in shared group chats, privacy leakage is a catastrophic failure mode.

### Non-Negotiable Rules
1. **Explicit Channel Scope**: Every inbound envelope carries `scope: "dm" | "group"` and an explicit `channel_id`.
2. **Strict Outbound Gate**: Before `say` posts to any channel where `scope != "dm"`, the agent (and optionally a deterministic bridge filter) MUST verify:
   - Zero private user data (personal schedules, finances, health, family details, local file paths, credentials) appears in the payload.
   - The target `channel_id` matches the conversation being answered (preventing cross-channel misfires).
3. **Separate Memory Context**: Group chat logs are stored separately from private personal diaries so casual group chatter never pollutes private memory—and private diary entries are never loaded when replying in a public or semi-public group.
