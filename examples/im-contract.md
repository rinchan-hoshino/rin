# Thin IM Bridge Contract (`examples/im-contract.md`)

Platform-agnostic interface between any chat platform (Telegram, Discord, Slack, Lark, etc.) and the agent brain (Layer 3).

---

## 1. Unified Inbound Event Envelope (JSON Schema)

Every inbound message or reaction that passes the bridge's zero-token filter is normalized into this JSON envelope before entering the agent queue:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "InboundIMEvent",
  "type": "object",
  "required": [
    "schema_version",
    "event_id",
    "timestamp",
    "platform",
    "scope",
    "channel_id",
    "sender",
    "message"
  ],
  "properties": {
    "schema_version": { "type": "string", "const": "1.0" },
    "event_id": { "type": "string" },
    "timestamp": { "type": "string", "format": "date-time" },
    "platform": { "type": "string", "examples": ["telegram", "discord", "slack", "lark"] },
    "scope": { "type": "string", "enum": ["dm", "group"] },
    "channel_id": { "type": "string" },
    "channel_name": { "type": "string" },
    "traffic_light": { "type": "string", "enum": ["red", "yellow", "clear"] },
    "sender": {
      "type": "object",
      "required": ["id", "display_name", "is_owner"],
      "properties": {
        "id": { "type": "string" },
        "display_name": { "type": "string" },
        "is_owner": { "type": "boolean" }
      }
    },
    "message": {
      "type": "object",
      "required": ["id", "text"],
      "properties": {
        "id": { "type": "string" },
        "text": { "type": "string" },
        "reply_to_id": { "type": ["string", "null"] },
        "attachments": {
          "type": "array",
          "items": {
            "type": "object",
            "required": ["type", "local_path"],
            "properties": {
              "type": { "type": "string", "enum": ["image", "audio", "file"] },
              "local_path": { "type": "string" },
              "mime_type": { "type": "string" }
            }
          }
        }
      }
    }
  }
}
```

### Example Payload

```json
{
  "schema_version": "1.0",
  "event_id": "evt_20260415_091204_a1b2",
  "timestamp": "2026-04-15T09:12:04Z",
  "platform": "telegram",
  "scope": "dm",
  "channel_id": "chat_owner_dm",
  "channel_name": "Direct Message",
  "traffic_light": "red",
  "sender": {
    "id": "usr_owner",
    "display_name": "Alex",
    "is_owner": true
  },
  "message": {
    "id": "msg_9842",
    "text": "Can you check whether the staging backup finished?",
    "reply_to_id": null,
    "attachments": []
  }
}
```

---

## 2. Outbound & Inspection Primitives (`peek / say / recall`)

The agent interacts with chat exclusively through three minimal commands (exposed as CLI scripts or MCP tools):

### `peek`
Read recent messages from a channel to refresh context before replying.

```text
Input:
  channel_id   (string, required)
  limit        (integer, optional, default: 15, max: 50)

Output (JSON):
  {
    "channel_id": "chat_owner_dm",
    "scope": "dm",
    "messages": [
      { "id": "msg_9841", "sender": "assistant", "timestamp": "...", "text": "..." },
      { "id": "msg_9842", "sender": "Alex", "timestamp": "...", "text": "..." }
    ]
  }
```

### `say`
Send a message (or a short bubble sequence) to a channel.

```text
Input:
  channel_id   (string, required)
  text         (string, required)
  reply_to_id  (string, optional)
  attachments  (array of local file paths, optional)

Output (JSON):
  {
    "ok": true,
    "message_id": "msg_9843",
    "channel_id": "chat_owner_dm",
    "scope": "dm"
  }

Privacy Guardrail:
  If scope == "group", the bridge logs the outbound send under group audit
  and enforces any configured sensitive-pattern blocker before transmitting.
```

### `recall`
Delete or unsend a previously sent message (e.g., to correct a typo or accidental send).

```text
Input:
  channel_id   (string, required)
  message_id   (string, required)

Output (JSON):
  {
    "ok": true,
    "recalled_id": "msg_9843"
  }
```

---

## 3. Channel Traffic-Light State Machine

The bridge tracks a 3-state badge per channel so the agent never wastes tokens on pure acknowledgments or already-handled threads.

| Current State | Trigger Event | Next State | Wakes LLM? |
| :--- | :--- | :--- | :--- |
| `clear` | New actionable message from user | `red` (`🔴`) | **Yes** |
| `clear` | Pure ack reaction (`✅`, `👍`) or bot's own echo | `clear` | **No (0 tokens)** |
| `red` (`🔴`) | Agent replies and finishes request | `clear` | — |
| `red` (`🔴`) | Agent replies "working on it" / delegates to subagent | `yellow` (`🟡`) | — |
| `red` (`🔴`) | User marks clear / sends configured resolve marker | `clear` | **No (0 tokens)** |
| `yellow` (`🟡`) | Subagent completes or timer fires | `red` (`🔴`) | **Yes** |
| `yellow` (`🟡`) | User sends a new follow-up message | `red` (`🔴`) | **Yes** |
| `yellow` (`🟡`) | User cancels / marks resolved | `clear` | **No (0 tokens)** |
