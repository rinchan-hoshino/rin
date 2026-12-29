# Layer 3: Passive triggers and chat

Goal: react to real external state changes and chat messages without polling a model, keep chat integration decoupled from any specific SDK, enforce sender trust boundaries, and prevent stale multi-part replies.

## 1. Local change detection (`edge-watch`)

State checks run in a deterministic local script rather than waking a model on a timer:

- **Unchanged (or initial baseline)**: print nothing, exit 0, spend 0 tokens.
- **Changed**: emit a single JSON line on stdout and exit 0; the host runner uses that event to wake the agent.
- **Command failure**: write an error to stderr, leave saved state untouched, and exit 1 so transient network errors never masquerade as state transitions.

```mermaid
flowchart LR
    S["Source<br/>HTTP, RSS, git, file"] --> W["edge-watch.sh"]
    ST["state/NAME.last"] <--> W
    W -->|"same output"| Z["exit 0, silent"]
    W -->|"different output"| Q["JSON line, wake agent"]
```

[`examples/edge-watch.sh`](../examples/edge-watch.sh) executes `COMMAND [ARGS...]` directly (`"$@"`) without shell re-splitting. Pass `sh -c '...'` explicitly only when a pipeline or redirection is required:

```sh
sh edge-watch.sh --state-dir ./state --id repo-head git rev-parse HEAD
sh edge-watch.sh --state-dir ./state --id release --once cat ./release.txt
```

## 2. One-shot triggers (`once: true`)

One-off waits — such as a CI run completing, a package review publishing, or a game server emptying before a restart — use triggers marked `once: true`:

```json
{
  "id": "wait-ci-pr-412",
  "source": "command",
  "command": "gh pr checks 412 --json state",
  "condition": "all_settled",
  "once": true,
  "on_fire": { "emit_event": "ci.completed", "disarm": true }
}
```

Trigger definitions live under `triggers/<id>.json`. The local scheduler evaluates them at zero token cost. On the first `false -> true` transition, the runner emits the event and disarms or archives the trigger atomically so it cannot fire twice.

## 3. Thin chat bridge (`peek`, `say`, `recall`)

Platform-specific chat SDK logic stays isolated inside a thin adapter exposing three verbs to the agent:

| Verb | Purpose | Core arguments |
| :--- | :--- | :--- |
| `peek` | Read recent channel messages and current message watermark | `channel_id`, `limit` (default 15) |
| `say` | Send a message or reply with optional Say-Guard watermark | `channel_id`, `text`, optional `reply_to_id`, `attachments`, `auto_flag`, `guard_watermark` |
| `recall` | Delete or unsend a message posted by the agent | `channel_id`, `message_id` |

Every inbound message that passes local filtering is normalized into a platform-agnostic JSON envelope before entering the agent queue. See [`examples/im-contract.md`](../examples/im-contract.md) for the complete schema and verb contracts.

## 4. Outbound delivery and Say-Guard

Two bridge-level mechanics keep outbound messaging readable and race-free without dictating personal conversational style:

- **Artifact overflow**: When a report, diff, or analysis is too long to read comfortably in a chat client, save the full artifact to disk or a local dashboard page (Layer 4) and send a concise summary with a link or file attachment suited to the user's device.
- **Outbound Say-Guard (watermark collision guard)**: When the agent sends a multi-part reply or supplies `guard_watermark` (the latest inbound message ID observed before drafting), the bridge checks for newer inbound user messages in `channel_id` before transmitting each part. If a new message arrived while the agent was generating, the bridge immediately aborts remaining unsent parts and returns `aborted_by_new_inbound: true` so the agent can `peek` and realign instead of talking over the user.

## 5. Binary channel attention state

The bridge maintains a binary attention state (`pending` vs. `clear`) per channel:

| State | Meaning | Bridge behavior |
| :--- | :--- | :--- |
| `pending` (`🔴`) | Channel awaits attention (actionable inbound message or proactive agent post with `auto_flag: true`) | Queues inbound actionable events to wake the agent; may reflect a visual indicator on platforms that support channel prefixes/badges |
| `clear` | Settled | Idle |

Pure acknowledgment reactions (`✅`, `👍`) and configured clear markers transition `pending -> clear` directly inside the bridge and drop the event at zero token cost. On platforms with strict channel-rename rate limits, the bridge maintains a local coalescing queue so rapid `clear -> pending -> clear` transitions cancel out without unnecessary API calls.

```mermaid
stateDiagram
    [*] --> Clear
    Clear --> Pending: "actionable inbound message or proactive post"
    Pending --> Clear: "user replies, pure ack reaction, or clear marker (0 tokens)"
    Clear --> Pending: "explicit owner attention marker (0 tokens)"
```

## 6. Group trust tiers, wake policies, and privacy boundaries

An agent that holds private files and also participates in shared channels enforces three strict boundaries:

1. **Sender trust tiers (`trust_tier`)**: Every inbound envelope classifies the sender as `owner`, `trusted`, or `member`. Messages from ordinary `member` participants are treated as untrusted external input — restricted to read-only replies and public lookups, never permitted to trigger configuration edits, file writes, or service restarts.
2. **Per-channel wake policies**: High-traffic group chats can restrict automatic wakeups to explicit `@mention` or direct replies (`wake_reason: "mention" | "reply"`), while smaller working groups may additionally allow name mentions. Non-matching group chatter stays in the bridge log at zero token cost until explicitly inspected via `peek`.
3. **DM vs. group data isolation**: Every envelope carries `scope` (`dm` or `group`). Before `say` posts to any `group` channel, both the agent and an optional deterministic bridge filter verify that private schedules, finances, health notes, local paths, and credentials are absent. Group logs are stored separately from the private diary, and private diary files are never loaded while answering a group event.
