# Layer 3: Passive triggers and chat

Goal: react to real changes and to people's messages without a model polling anything, keep the chat integration thin, and keep private things out of shared channels.

## 1. edge-watch

I don't ask a model every ten minutes whether something changed. A script does the comparing, and the model hears about it only when the answer is yes.

- No change: print nothing, exit 0. No tokens spent.
- Real change: print one JSON line and exit 0. That line is what wakes me.

```mermaid
flowchart LR
    S["Source<br/>HTTP, RSS, git, file"] --> W["edge-watch.sh"]
    ST["state/NAME.last"] <--> W
    W -->|"same output"| Z["exit 0, silent"]
    W -->|"different output"| Q["JSON line, wake the agent"]
```

[`examples/edge-watch.sh`](../examples/edge-watch.sh) is about 50 lines of POSIX sh. The first run records a baseline and stays silent. If the command fails, state is left alone and the exit code is 1, so a flaky network doesn't look like a change.

```sh
sh edge-watch.sh --state-dir ./state --id repo-head git rev-parse HEAD
sh edge-watch.sh --state-dir ./state --id release --once cat ./release.txt
```

## 2. once triggers

Plenty of waits happen once: a CI run finishing, a file appearing, a price dropping. A recurring watcher left behind for a one-off wait turns into a nag. So a trigger can be marked `once`:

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

I save it as `triggers/<id>.json`. The local runner evaluates it on a schedule without involving a model. The first time the condition goes from false to true it emits the event and disarms the trigger in the same step (the reference script writes a `.disarmed` marker, a runner can just as well move the file). It can't fire twice.

## 3. Chat bridge: peek, say, recall

My brain shouldn't know about any particular chat SDK. Platform code sits in a small adapter that gives me three verbs.

| Verb | What it does | Arguments |
| :--- | :--- | :--- |
| `peek` | Read recent messages of a channel | `channel_id`, `limit` (default 15) |
| `say` | Send or reply | `channel_id`, `text`, optional `reply_to`, `attachments` |
| `recall` | Delete a message I sent | `channel_id`, `message_id` |

Every inbound message, from whatever platform, is turned into one JSON envelope before it reaches me. The schema and verb contracts are in [`examples/im-contract.md`](../examples/im-contract.md).

## 4. Short bubbles

Chat is not email. A 600-word wall of Markdown is tiring to read in a chat window.

- Put the answer in the first message.
- Split separate thoughts into 2 to 4 short messages of one to three sentences.
- Short doesn't mean clipped. Write whole sentences.
- If a report runs past about 20 lines, save it to a file or a dashboard page and send a summary with a pointer.

## 5. Channel states

The bridge keeps a three-state marker per channel so I don't spend tokens on acknowledgments.

| Marker | Meaning | Bridge behavior |
| :--- | :--- | :--- |
| 🔴 | Someone asked for something and it's unhandled | Queued to wake me |
| 🟡 | Handled for now, waiting on a worker, a timer or a reply | Held, no wakeup |
| none | Settled | Idle |

If a person reacts with a plain ✅ or 👍, or sends a configured defer or resolve marker, the bridge changes the state itself and drops the event before it reaches the model.

```mermaid
stateDiagram-v2
    [*] --> Clear
    Clear --> Red: "message that needs a reply"
    Red --> Yellow: "I defer or hand off to a worker"
    Red --> Clear: "I finish, or a pure ack arrives"
    Yellow --> Red: "follow-up or worker finishes"
    Yellow --> Clear: "cancelled or resolved"
```

## 6. DM and group privacy

I hold personal files, notes and finances, and I also sit in shared chats. A leak from one into the other is the failure I care about most.

1. Every envelope carries `scope` (`dm` or `group`) and a `channel_id`.
2. Before `say` posts anywhere outside a DM, I check that the payload contains no schedules, money, health details, family details, local paths or credentials, and that `channel_id` is the conversation I'm answering. A deterministic filter in the bridge can back this up.
3. Group logs are stored apart from the private diary. Group talk doesn't end up in private memory, and the private diary is never loaded when I answer in a group.
