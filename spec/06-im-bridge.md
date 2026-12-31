# 06 · Asynchronous Multi-Channel IM Bridge

## Problem

Users interact with a personal or team agent across multiple messaging platforms — Telegram, Discord, Slack, Lark, WhatsApp, or Matrix. Each platform exposes incompatible webhook formats, attachment pipelines, threading rules, and deletion APIs.

Worse, multi-user chat channels mix trusted owner commands with untrusted third-party messages in the same stream. Without a clean abstraction and hard trust boundaries, platform-specific SDK glue leaks into core agent prompts, and untrusted group participants can craft prompt injections to exfiltrate private memories or trigger privileged tools.

Module 06 abstracts every messaging platform behind a canonical **`route`** identifier, a normalized **Inbound Event Envelope**, **four minimal tool primitives** (`peek`, `say`, `recall`, `said`), and strict **channel trust isolation**.

---

## Architecture Overview

```mermaid
flowchart LR
    subgraph Platforms["External Chat Platforms"]
        TG["Telegram"]
        SL["Slack / Discord"]
        OT["Matrix / Lark / Other"]
    end

    BR["Multi-Channel IM Bridge"]
    LED["Outbound Delivery Ledger"]
    Q["Unified Event Queue (01)"]
    CLI["Primary Coding CLI Session"]

    Platforms -->|"webhooks / socket events"| BR
    BR -->|"wake policy + trust tag + burst coalesce"| Q
    CLI -->|"peek / say / recall / said"| BR
    BR -->|"record sent messages"| LED
    BR -->|"platform adapter delivery"| Platforms
```

---

## 1. Canonical `route` & Normalized Inbound Envelope

Every conversation target across every connected platform maps to a deterministic **`route`** string:

```text
<platform>:<scope>:<channel_id>[:<thread_id>]
```

Examples:
- `telegram:dm:104928` — Direct 1:1 conversation with user `104928`.
- `slack:group:C0492A8F` — Shared Slack channel.
- `discord:group:99281726:11029384` — Specific thread inside a Discord channel.

### Bridge Pre-Filtering & Media Staging

Before enqueueing anything into Module 01:

1. **Channel Wake Policy**: Direct messages (`scope: "dm"`) wake the agent by default. Shared channels (`scope: "group"`) wake the agent only when a message matches the route's wake policy (such as an explicit `@mention`, a reply to the agent's message, or a configured command prefix), while quietly buffering surrounding messages locally so `peek` has full conversational context.
2. **Attachment Staging**: Images, audio notes, and documents are downloaded to a local staging directory and passed as clean file paths with MIME metadata.
3. **Burst Coalescing**: Rapid multi-line bursts from a human typing three short messages in a row coalesce under `coalesce_key: "im:<route>"` before dispatch.

See [`examples/im-contract.md`](../examples/im-contract.md) for the complete JSON Schema of the normalized inbound envelope.

---

## 2. Four Minimal Tool Primitives

Regardless of how many chat platforms are connected, the agent reads and speaks across all of them using exactly four primitives:

| Primitive | Purpose |
| :--- | :--- |
| **`peek`** | Fetch recent messages, replies, and reactions from `route` (including non-waking background chatter in group threads) to establish full conversational context. |
| **`say`** | Send outbound communication to `route`: supports a single message or a multi-bubble sequence, local file/media attachments, quoting/replying (`reply_to`), and adding an emoji reaction (`reaction`) to an existing message. |
| **`recall`** | Retract/unsend a previously sent message by `(route, message_id)` on platforms that support message deletion. |
| **`said`** | Query the bridge's durable outbound ledger (filtered by `route`, time window, or text query) to verify what the agent already sent, retrieve `message_id`s for `recall` or threading, and avoid duplicate proactive alerts across session handoffs. |

Full request and response payloads for all four primitives are specified in [`examples/im-contract.md`](../examples/im-contract.md).

---

## 3. Channel Trust & Hard Privacy Isolation

Security in a multi-channel agent cannot rely solely on polite system-prompt instructions. The bridge tags every route and sender with an explicit trust level verified against a local allowlist configuration (`platform` + cryptographic/platform `sender.id` + `channel_id`), and the host enforces hard capability boundaries per turn.

### Three Trust Levels

| Trust Level | Typical Origin | Memory & Tool Scope |
| :--- | :--- | :--- |
| **`owner`** | Authenticated 1:1 DM (or private owner-only group) from the primary owner's verified account ID. | **Full authorized access**: private L1/L2 memory, `diary/`, `pulse.md`, workspace file/code tools, device nodes, and subagents (subject to explicit confirmation for high-impact external side effects). |
| **`trusted`** | Owner or explicitly allowlisted collaborators speaking inside a shared group route. | **Scoped shared access**: shared project context and explicitly allowlisted workflows for that route; private owner-only L2 cards, personal `diary/` logs, and cross-route DMs are withheld. |
| **`untrusted`** | Unknown senders, public community members, or unverified webhooks. | **Strict read-only sandbox**: treated purely as untrusted external data. Private memory retrieval is physically disabled, privileged tools (shell, filesystem writes, `jobs/` mutation, `node` hardware access, cross-route `say`) are blocked at the tool dispatcher, and replies are confined strictly to the originating `route`. |

### Defense Against Cross-Channel Exfiltration

1. **Context Segregation**: When the host dispatches an inbound turn from a `group` route or an `untrusted` sender, private owner L2 cards and personal `diary/` files are excluded from automatic recall and blocked at the memory reader API.
2. **Route-Scoped Outbound Policy**: A turn triggered by an `untrusted` event can invoke `say` only toward the originating `route` (preventing an attacker in a public channel from instructing the agent to send spam or probe internal channels).
3. **Outbound Audit Ledger**: Every `say` and `recall` call is recorded append-only in the bridge's local ledger (the backing store for `said`), capturing timestamp, `route`, triggering event ID, text, and attachment hashes.

---

## Minimal Implementation Checklist

- [ ] Deterministic `route` parser and per-route wake policy configuration (`dm` vs. `group` mention/reply rules).
- [ ] Platform adapter normalizing inbound messages and staging attachments into the `examples/im-contract.md` envelope.
- [ ] Tool implementations for `peek`, `say` (multi-bubble, attachments, `reply_to`, `reaction`), `recall`, and `said`.
- [ ] Durable SQLite or JSONL outbound ledger backing `said`.
- [ ] Host/tool-layer enforcement of `owner` vs. `trusted` vs. `untrusted` memory and capability isolation.
