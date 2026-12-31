# Multi-Channel IM Bridge Contract

Reference data schemas and tool signatures for [`spec/06-im-bridge.md`](../spec/06-im-bridge.md).

---

## 1. Canonical `route` Format

Every messaging destination across connected chat platforms uses a single deterministic address string:

```text
<platform>:<scope>:<channel_id>[:<thread_id>]
```

- `platform`: Lowercase adapter identifier (`telegram`, `slack`, `discord`, `lark`, `matrix`, `whatsapp`).
- `scope`: `"dm"` (1:1 private conversation) or `"group"` (multi-participant room, channel, or thread).
- `channel_id`: Platform-native conversation or room ID.
- `thread_id`: Optional sub-thread or topic ID within a channel.

---

## 2. Inbound Event Envelope (JSON Schema)

Messages that satisfy a route's wake policy are normalized into this envelope and pushed into the Unified Event Queue (`spec/01-daemon-and-queue.md`) with `source: "im"` and `priority: 10`:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "InboundIMEnvelope",
  "type": "object",
  "required": ["id", "ts", "route", "platform", "scope", "sender", "message"],
  "properties": {
    "id": { "type": "string" },
    "ts": { "type": "string", "format": "date-time" },
    "route": { "type": "string" },
    "platform": { "type": "string" },
    "scope": { "type": "string", "enum": ["dm", "group"] },
    "channel_name": { "type": "string" },
    "wake_reason": {
      "type": "string",
      "enum": ["dm", "mention", "reply", "command"]
    },
    "sender": {
      "type": "object",
      "required": ["id", "name", "trust"],
      "properties": {
        "id": { "type": "string" },
        "name": { "type": "string" },
        "trust": { "type": "string", "enum": ["owner", "trusted", "untrusted"] }
      }
    },
    "message": {
      "type": "object",
      "required": ["id", "text"],
      "properties": {
        "id": { "type": "string" },
        "text": { "type": "string" },
        "reply_to": { "type": ["string", "null"] },
        "reactions": {
          "type": "array",
          "items": { "type": "string" }
        },
        "attachments": {
          "type": "array",
          "items": {
            "type": "object",
            "required": ["kind", "path"],
            "properties": {
              "kind": { "type": "string", "enum": ["image", "audio", "video", "file"] },
              "path": { "type": "string" },
              "mime_type": { "type": "string" },
              "name": { "type": "string" }
            }
          }
        }
      }
    },
    "messages": {
      "type": "array",
      "description": "Optional chronological list when rapid consecutive messages on the same route are coalesced before turn dispatch.",
      "items": {
        "type": "object",
        "required": ["id", "ts", "sender_id", "sender_name", "text"],
        "properties": {
          "id": { "type": "string" },
          "ts": { "type": "string", "format": "date-time" },
          "sender_id": { "type": "string" },
          "sender_name": { "type": "string" },
          "text": { "type": "string" },
          "attachments": { "type": "array", "items": { "type": "string" } }
        }
      }
    }
  }
}
```

### Example Inbound Payload

```json
{
  "id": "im_20260501_091204_a1b2",
  "ts": "2026-05-01T09:12:04Z",
  "route": "telegram:dm:104928",
  "platform": "telegram",
  "scope": "dm",
  "channel_name": "Direct Message",
  "wake_reason": "dm",
  "sender": {
    "id": "104928",
    "name": "Alex",
    "trust": "owner"
  },
  "message": {
    "id": "msg_9842",
    "text": "Can you check whether the staging backup finished?",
    "reply_to": null,
    "reactions": [],
    "attachments": []
  }
}
```

---

## 3. Outbound & Inspection Primitives (`peek`, `say`, `recall`, `said`)

The agent interacts with every connected chat platform through four uniform primitives (exposed via local CLI binaries or MCP tools).

### `peek` — Read Channel Context

Fetch recent messages from `route` (including non-waking background discussion in group channels).

Request:
```json
{
  "route": "slack:group:C0492A8F",
  "limit": 20,
  "before": null
}
```

Response:
```json
{
  "route": "slack:group:C0492A8F",
  "scope": "group",
  "messages": [
    {
      "id": "1714554601.001200",
      "ts": "2026-05-01T09:10:01Z",
      "sender": { "id": "U0291", "name": "Sam", "trust": "trusted" },
      "text": "Rolling out release v1.8.2 to staging now.",
      "reply_to": null,
      "reactions": ["🚀"],
      "attachments": []
    }
  ]
}
```

### `say` — Send Messages, Attachments, Quotes, or Reactions

Send a single bubble, a multi-bubble sequence, local file attachments, a quoted reply, or an emoji reaction on `route`.

Request:
```json
{
  "route": "telegram:dm:104928",
  "messages": [
    "Staging backup completed at 09:04 UTC (snapshot `snap_20260501_0904`, 1.4 GB).",
    "Attached the verification checksum report below."
  ],
  "reply_to": "msg_9842",
  "attachments": [
    "/tmp/reports/backup-verify-20260501.txt"
  ],
  "reaction": {
    "message_id": "msg_9842",
    "emoji": "✅"
  }
}
```

(`text` may be passed as a shorthand string in place of a single-element `messages` array; `reaction` may also be sent standalone without text bubbles.)

Response:
```json
{
  "ok": true,
  "route": "telegram:dm:104928",
  "message_ids": ["msg_9843", "msg_9844"]
}
```

### `recall` — Retract a Sent Message

Unsend or delete a message previously delivered by the agent on platforms that support message retraction.

Request:
```json
{
  "route": "telegram:dm:104928",
  "message_id": "msg_9844"
}
```

Response:
```json
{
  "ok": true,
  "route": "telegram:dm:104928",
  "recalled_id": "msg_9844"
}
```

### `said` — Query Sent Message History

Inspect the bridge's durable outbound ledger to confirm prior notifications, look up `message_id`s for `recall` or follow-up threading, and prevent duplicate alerts across session rotations.

Request:
```json
{
  "route": "telegram:dm:104928",
  "limit": 10,
  "query": "backup"
}
```

Response:
```json
{
  "items": [
    {
      "message_id": "msg_9843",
      "ts": "2026-05-01T09:12:19Z",
      "route": "telegram:dm:104928",
      "reply_to": "msg_9842",
      "text": "Staging backup completed at 09:04 UTC (snapshot `snap_20260501_0904`, 1.4 GB).",
      "attachments": [],
      "recalled": false
    }
  ]
}
```

---

## 4. Trust & Privacy Boundary Rules

| Sender / Route Trust | Private Memory & `diary/` | Workspace Write & Shell Tools | Outbound `say` Scope |
| :--- | :--- | :--- | :--- |
| `owner` | Full read/write access | Enabled (with confirmation for high-impact external side effects) | Any configured route |
| `trusted` | Excluded (shared project context only) | Scoped to allowlisted shared workflows for that route | Originating route only |
| `untrusted` | Physically blocked at host/reader layer | Disabled (read-only public Q&A sandbox) | Originating route only |
