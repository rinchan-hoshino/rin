# Chat bridge contract

The interface between any chat platform (Telegram, Discord, Slack, Lark, and similar) and the agent in Layer 3.

---

## 1. Inbound event envelope (JSON Schema)

Every inbound message or reaction that passes the bridge's local filter is normalized into this JSON envelope before entering the agent queue:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "InboundIMEvent",
  "type": "object",
  "required": [
    "event_id",
    "timestamp",
    "platform",
    "scope",
    "channel_id",
    "sender",
    "message"
  ],
  "properties": {
    "event_id": { "type": "string" },
    "timestamp": { "type": "string", "format": "date-time" },
    "platform": { "type": "string", "examples": ["telegram", "discord", "slack", "lark"] },
    "scope": { "type": "string", "enum": ["dm", "group"] },
    "channel_id": { "type": "string" },
    "channel_name": { "type": "string" },
    "attention_state": { "type": "string", "enum": ["pending", "clear"] },
    "wake_reason": { "type": "string", "enum": ["dm", "mention", "reply", "name", "command"] },
    "sender": {
      "type": "object",
      "required": ["id", "display_name", "trust_tier"],
      "properties": {
        "id": { "type": "string" },
        "display_name": { "type": "string" },
        "trust_tier": { "type": "string", "enum": ["owner", "trusted", "member"] }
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

### Trust tier semantics

- `owner`: direct primary user. Full authorized tool scope subject to confirmation boundaries.
- `trusted`: explicitly allowlisted collaborators or family members in designated channels. Can trigger configured shared workflows without exposing private owner data.
- `member`: ordinary group participants. Treated as untrusted external input — restricted to read-only replies and public information queries, never permitted to trigger configuration changes, service restarts, or privileged writes.

### Example payload

```json
{
  "event_id": "evt_20260415_091204_a1b2",
  "timestamp": "2026-04-15T09:12:04Z",
  "platform": "telegram",
  "scope": "dm",
  "channel_id": "chat_owner_dm",
  "channel_name": "Direct Message",
  "attention_state": "pending",
  "wake_reason": "dm",
  "sender": {
    "id": "usr_owner",
    "display_name": "Alex",
    "trust_tier": "owner"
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

## 2. Outbound and inspection verbs (`peek / say / recall`)

The agent interacts with chat through three minimal commands (exposed as CLI scripts or MCP tools):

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
    "watermark_id": "msg_9842",
    "messages": [
      { "id": "msg_9841", "sender": "assistant", "timestamp": "...", "text": "..." },
      { "id": "msg_9842", "sender": "Alex", "timestamp": "...", "text": "..." }
    ]
  }
```

### `say`
Send a message (or a multi-part sequence) to a channel with optional Say-Guard watermark protection.

```text
Input:
  channel_id      (string, required)
  text            (string, required)
  reply_to_id     (string, optional)
  attachments     (array of local file paths, optional)
  auto_flag       (boolean, optional, default: true; set false for silent routine broadcasts)
  guard_watermark (string, optional; latest inbound message id observed before generating this reply)

Output (JSON):
  {
    "ok": true,
    "message_id": "msg_9843",
    "channel_id": "chat_owner_dm",
    "scope": "dm",
    "aborted_by_new_inbound": false
  }

Guardrails:
  1. Privacy: If scope == "group", the bridge logs the outbound send under group audit
     and enforces any configured sensitive-pattern blocker before transmitting.
  2. Say-Guard: When sending multi-part messages or when guard_watermark is provided,
     the bridge checks for newer inbound user messages in channel_id before each part.
     If a newer message arrived, remaining unsent parts are aborted immediately and
     returned with aborted_by_new_inbound: true so the agent can re-read and realign.
```

### `recall`
Delete or unsend a previously sent message (for example, to correct a typo or accidental send).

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

## 3. Binary channel attention state

The bridge tracks a binary attention state (`pending` vs. `clear`) per channel so routine acknowledgments consume zero tokens and platforms with channel-rename rate limits can coalesce rapid state flips locally.

| Current state | Trigger event | Next state | Wakes agent? |
| :--- | :--- | :--- | :--- |
| `clear` | Actionable message matching channel wake policy | `pending` (`🔴`) | **Yes** |
| `clear` | Agent proactive post with `auto_flag: true` | `pending` (`🔴`) | No |
| `clear` | Pure ack reaction (`✅`, `👍`) or silent broadcast (`auto_flag: false`) | `clear` | **No (0 tokens)** |
| `pending` (`🔴`) | User replies in channel or posts configured clear marker (`✅`) | `clear` | Only if reply is actionable |
| `pending` (`🔴`) | Pure ack reaction (`✅`, `👍`) | `clear` | **No (0 tokens)** |
| `clear` | Explicit attention marker (`🔴`) from owner | `pending` (`🔴`) | **No (0 tokens)** |
