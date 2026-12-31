# Layer 3: Passive triggers, chat, and native CLI host

Goal: react to real external state changes and chat messages without polling a model, keep chat integration decoupled from any specific SDK, supervise a persistent native coding CLI cleanly with slim safety-only hooks, enforce sender trust boundaries, and optionally pair the bridge with a keyboard-first terminal chat workbench.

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

One-off waits — such as a build completing, a package review publishing, or a server emptying before a restart — use triggers marked `once: true`:

```json
{
  "id": "wait-release-412",
  "source": "command",
  "command": "scripts/check-release-status 412",
  "condition": "all_settled",
  "once": true,
  "on_fire": { "emit_event": "release.completed", "disarm": true }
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

Every inbound message that passes local filtering is normalized into a platform-agnostic JSON envelope before entering the agent queue. When rapid sequential messages from the same channel are coalesced into one turn, the envelope attaches structured `batch_items` preserving each individual message's sender, timestamp, ID, and media attachments. See [`examples/im-contract.md`](../examples/im-contract.md) for the complete schema and verb contracts.

## 4. Outbound delivery and Say-Guard

Two bridge-level mechanics keep outbound messaging readable and race-free without dictating personal conversational style:

- **Artifact overflow**: When a report, diff, or analysis is too long to read comfortably in a chat client, save the full artifact to disk or a local dashboard page (Layer 4) and send a concise summary with a link or file attachment suited to the user's device.
- **Pre-speech Say-Guard (monotonic watermark guard)**: The bridge persists a monotonic per-route `seen` watermark advanced deterministically whenever an inbound event is pushed to the agent, inspected via `peek`, allowed on `say`, or returned on a Say-Guard block (with cold-start baseline initialization so first sends never falsely self-block). Once — immediately **before** transmitting a reply (never interrupting mid-bubble once a short reply sequence has started) — the bridge checks for newer actionable inbound messages in `channel_id`. If a new message arrived while the agent was thinking, the send aborts pre-flight with `aborted_by_new_inbound: true` and echoes the unseen messages so the agent can realign instead of talking over the user.

## 5. Binary channel attention state

The bridge maintains a binary attention state (`pending` vs. `clear`) per channel:

| State | Meaning | Bridge behavior |
| :--- | :--- | :--- |
| `pending` (`🔴`) | Channel awaits attention (actionable inbound message or proactive agent post with `auto_flag: true`) | Queues inbound actionable events to wake the agent; may reflect a visual indicator on platforms that support channel prefixes/badges |
| `clear` | Settled | Idle |

Pure acknowledgment reactions (`✅`, `👍`) and configured clear markers transition `pending -> clear` directly inside the bridge and drop the event at zero token cost. On platforms with strict channel-rename rate limits, the bridge maintains a local coalescing queue so rapid `clear -> pending -> clear` transitions cancel out with zero API calls.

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
2. **Per-channel wake policies**: High-traffic group chats can restrict automatic wakeups to explicit `@mention` or direct replies (`wake_reason: "mention" | "reply"`), while smaller working groups may additionally allow name mentions or a lightweight zero-output-token attention gate over batched ambient chatter. Non-matching group chatter stays in the bridge log at zero token cost until explicitly inspected via `peek`.
3. **DM vs. group data isolation**: Every envelope carries `scope` (`dm` or `group`). Before `say` posts to any `group` channel, both the agent and an optional deterministic bridge filter verify that private schedules, finances, health notes, local paths, and credentials are absent. Group logs are stored separately from the private diary, and private diary files are never loaded while answering a group event.

## 7. Native CLI session supervision and slim lifecycle hooks

When running a coding CLI as a 24/7 resident main session behind the bridge, rely on official interfaces and keep lifecycle hooks minimal:

- **Container-only `tmux` + official RPC/push**: Keep the native CLI TUI inside a supervised `tmux` session (`has-session` / `new-session` / `kill-session`), pushing inbound turns through the CLI's official message-send command and polling readiness via its official status RPC. Avoid scraping terminal panes or injecting synthetic keystrokes.
- **Runtime model truth and safe idle reload**: Report the actual runtime model observed in the session transcript tail alongside the configured settings model. If a CLI binary upgrade or explicit settings change causes `model_drift`, reload the supervised TUI **only** when confirmed fully idle (`idle` RPC state + quiet transcript window + empty message spool + zero active subagents + zero running descendant tool subprocesses).
- **Overnight-only idle rotation with daemon-side auto-commit**: Delegate routine mid-day context compaction to the CLI's native compaction threshold rather than forcing disruptive mid-day restarts. Prepare clean session handoffs only during quiet overnight windows after sustained idle, and let the external supervisor auto-commit the rotation once the turn finishes so the session never deadlocks trying to rotate itself mid-turn.
- **Slim, tight-matcher lifecycle hooks and lean MCP schemas**:
  - Register narrow tool matchers rather than catch-all hooks.
  - **`SessionStart` / `PreInvocation`**: deliver epoch-scoped L2 memory cards (0 bytes when unchanged), compact post-compaction truth pointers, and stateless soft context handoff reminders for workers; defer `sync-prompt.sh` only when workers are actively running.
  - **`PreToolUse`**: enforce only deterministic safety and boundary guards (blocking unpruned protected-root scans, blocking direct edits to synthesized `AGENTS.md`, enforcing main-session write allowlists, blocking nested worker spawns, and rejecting retired model IDs). Avoid brittle shell-command deny blacklists, stylistic gates, or mid-turn compaction hard cutoffs.
  - **`PostToolUse`**: apply safe UTF-8 head+tail truncation to verbose shell command output only (e.g., capping returned text around `24 KB / 240 lines` while preserving exit codes and leaving full output in scratch logs).
  - **`Stop`**: settle delivered events and flush spooled messages cleanly without injecting forced continuation loops.
  - Keep MCP tool schemas and responses terse to minimize per-turn context overhead.

## 8. Optional keyboard-first terminal chat workbench (TUI client)

Instead of switching between multiple chat apps or building a duplicate web chat box, you can attach a lightweight, keyboard-first terminal chat client to the bridge's local loopback HTTP+SSE API (`/api/tui/*`, specified in [`examples/im-contract.md`](../examples/im-contract.md)):

- **Transparent CLI aesthetic**: Inherit the host terminal background (`Color::Reset`) with zero solid chrome bars, single-line high-density peer rows with short-window same-sender folding, compact single-line quote/image stubs, and graceful degradation down to narrow panes.
- **Flat `Insert` ↔ `Browse` modal state machine**: Single-layer exclusive overlays (`Ctrl+G` grouped channel picker, on-demand image lightbox, optional quick privacy/workspace screen), zero-conflict global keys (leaving `Ctrl+B` free for `tmux`), WYSIWYG `Shift+Tab` bottom-bar channel cycling, and visual-span viewport scrolling (`j`/`k`/`g`/`G`).
- **On-demand media and idempotent delivery**: Never auto-fetch remote images while scrolling; open images only on demand in a compact lightbox with zoom toggle and native terminal graphics (Kitty / iTerm2 / `tmux` DCS / HalfBlock) using same-frame erase to prevent terminal ghosting. Send messages and uploads with idempotent `client_msg_id` keys and expose a fast `/status` command probing loopback `/api/now`.
