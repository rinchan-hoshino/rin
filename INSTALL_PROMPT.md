# Interactive Bootstrap Guide (`INSTALL_PROMPT.md`)

This document instructs a local coding CLI (Claude Code, Codex, Gemini CLI, OpenCode, Aider, or similar) how to bootstrap a **Rin** workspace progressively on the user's machine.

Follow the four phases below in order. Inspect the host environment first, ask one concise setup confirmation before writing outside temporary directories, build the **Two-Minute Core Loop** first, and then add only the optional modules the user selects.

---

## Phase 1: Probe the Host Environment & Confirm Scope

1. **Silently inspect the local environment** before asking questions:
   - Operating system and architecture (`uname -s -m` or Windows equivalent);
   - Available scripting/runtime tools (`sh`, `sqlite3`, `jq`, `python3`, `node`, `go`, `git`);
   - Native OS scheduler (`launchd` on macOS, `systemd --user` or `cron` on Linux, Task Scheduler on Windows);
   - Which coding CLI is currently running and what headless / session-resume / RPC flags it supports.

2. **Present a brief 3-line environment summary** and ask these four questions in a single message:
   1. **Workspace directory**: Where should the agent home live (for example `~/.rin` or `~/agent-workspace`)?
   2. **Modules to enable today**:
      - **Core Loop (default, ~2 min)**: `02` Memory + `03` Conditional Triggers + `04` Autonomous Pulse.
      - **Optional additions** (pick any now, or add later):
        - `01` Persistent Host & Unified Event Queue
        - `05` Multimodal & Device Node Bus (voice STT/TTS, camera/screen, sensors)
        - `06` Multi-Channel IM Bridge (Telegram, Slack, Discord, Lark, Matrix, etc.)
        - `07` Optional Dedicated Clients (local Web panel or voice companion over HTTP + SSE)
        - `08` Asynchronous Subagent Collaboration
   3. **External endpoints (if `05` or `06` selected)**: Which chat platform or local audio/vision devices should be wired first?
   4. **Persona & operating principles (optional)**: Any custom tone, domain focus, or working rules to place into `prompt/system-static.md` (or keep the clean neutral defaults for now)?

Wait for the user's confirmation before creating workspace files.

---

## Phase 2: Build the Two-Minute Core Loop (`02` + `03` + `04`)

Read [`spec/02-memory.md`](spec/02-memory.md), [`spec/03-triggers.md`](spec/03-triggers.md), and [`spec/04-pulse.md`](spec/04-pulse.md), along with `templates/*` and `examples/sync-prompt.sh` + `examples/edge-watch.sh`. Use small, dependency-light scripts idiomatic to the user's toolchain.

### 1. Workspace & Layered Memory (`spec/02-memory.md`)

1. Create the foundational directory tree and initialize a local Git repository (adding `state/` to `.gitignore` so triggers and skills are version-tracked while runtime cursors stay out of Git):
   ```text
   <workspace>/
   ├── AGENTS.md
   ├── prompt/
   │   ├── system-static.md
   │   └── system-dynamic.md
   ├── skills/
   │   └── dreaming/
   │       └── SKILL.md
   ├── diary/
   │   └── YYYY-MM-DD.md
   ├── memory/
   ├── pulse.md
   ├── jobs/
   │   └── .trash/
   ├── scripts/
   └── state/
       └── jobs/
   ```
2. Copy `templates/system-static.md` and `templates/system-dynamic.md` into `prompt/` (incorporating any user preferences), copy `examples/sync-prompt.sh` to `scripts/sync-prompt.sh`, and run it to generate `AGENTS.md`. If the host coding CLI expects a CLI-specific filename (`CLAUDE.md`, `GEMINI.md`, etc.), create a symlink pointing to `AGENTS.md`.
3. Copy `templates/dreaming.md` to `skills/dreaming/SKILL.md` and `templates/SKILL.md` to `skills/_template/SKILL.md`, and create today's `diary/YYYY-MM-DD.md`.
4. Initialize the two-tier memory store (`memory/memory.db` in SQLite with FTS5, or structured JSONL + JSON cards if `sqlite3` is unavailable) providing:
   - **L1**: Append-only `l1_events` stream (`seq`, `ts`, `session_id`, `origin`, `role`, `content`, `consolidated`) with full-text search;
   - **L2**: Canonical current-state cards (`entity_id`, `kind`, `title`, `aliases`, `updated_at`, `summary`, `attributes`, `provenance`) plus a small CLI helper to recall cards by topic, search L1, and overwrite L2 fields in place.

### 2. Conditional Trigger Engine (`spec/03-triggers.md`)

1. Copy `examples/edge-watch.sh` to `scripts/edge-watch.sh` (`chmod +x`).
2. Implement a compact local trigger runner (`scripts/run-triggers`) that scans `jobs/<id>/{job.json, prompt.md}`:
   - Evaluates `cron`, `interval`, and one-shot `at` schedules;
   - For jobs with `check`, pipes `{"now", "slot", "state"}` (loaded from `state/jobs/<id>.json`) to `check.command` on `stdin` and parses `{"ready", "state", "key", "payload"}` from `stdout`;
   - When `ready` is `false`, saves the updated `state` cursor atomically and exits at **zero LLM token cost**;
   - When `ready` is `true`, persists `state`, combines `prompt.md` with `payload`, and delivers the event to the host queue (Module 01) or invokes the coding CLI directly if Module 01 is not installed yet;
   - Moves fired one-shot `at` job directories cleanly to `jobs/.trash/<id>-<timestamp>/`.
3. Create `jobs/nightly-dreaming/{job.json, prompt.md}` scheduled during quiet hours (e.g., `0 4 * * *`) referencing `skills/dreaming/SKILL.md`, and register `scripts/run-triggers` with the OS scheduler.

### 3. Autonomous Pulse (`spec/04-pulse.md`)

1. Copy `templates/pulse.md` to `pulse.md`, replacing sample lines with initial `Follow-ups` (`[YYYY-MM-DD]`) and `Patrols` (`| last: YYYY-MM-DD`) relevant to the user.
2. Add a small helper `scripts/self-wake <iso-time-or-offset> [reason]` that writes/updates `jobs/self-wake/{job.json, prompt.md}` as a one-shot `at` trigger.

---

## Phase 3: Modular Opt-In Expansion

Read the corresponding specification file **only** for the optional modules the user asked to enable:

- **Module 01 — Persistent Host & Unified Event Queue** ([`spec/01-daemon-and-queue.md`](spec/01-daemon-and-queue.md)):
  Build a lightweight supervisor daemon backed by `state/queue.db` (or atomic queue spool) that serializes inbound `im`, `trigger`, `node`, `client`, and `subagent` envelopes by `(priority ASC, ts ASC)`, coalesces bursts by `coalesce_key`, drives a single persistent CLI session, and performs prompt synthesis (`scripts/sync-prompt.sh`), compaction, and seeded window handoffs strictly at idle turn boundaries.

- **Module 05 — Multimodal & Device Node Bus** ([`spec/05-senses.md`](spec/05-senses.md)):
  Stand up the local Node Bus broker (`node.list`, `node.pull`, `node.act`) staging binary captures as local files, and attach the user's chosen nodes (wake-word/STT dictation, local TTS output, camera/screen capture, or ambient sensors) with edge hysteresis and temporal debounce before pushing events to the queue.

- **Module 06 — Asynchronous Multi-Channel IM Bridge** ([`spec/06-im-bridge.md`](spec/06-im-bridge.md), [`examples/im-contract.md`](examples/im-contract.md)):
  Connect the requested chat platform adapter, normalize routes (`<platform>:<scope>:<channel_id>`), stage media locally, expose the four primitives (`peek`, `say`, `recall`, `said`) backed by an outbound ledger, and enforce hard memory/tool isolation between `owner`, `trusted`, and `untrusted` routes.

- **Module 07 — Optional Dedicated Clients** ([`spec/07-clients.md`](spec/07-clients.md)):
  Expose the loopback-bound (`127.0.0.1`) HTTP + SSE endpoints (`/api/status`, `/api/events`, `/api/messages`, `/api/memory/*`, `/api/jobs`, `/api/pulse`, `/api/artifacts/*`) reading and mutating the single canonical workspace files and SQLite tables directly, and scaffold the requested web panel or voice companion.

- **Module 08 — Asynchronous Subagent Collaboration** ([`spec/08-subagents.md`](spec/08-subagents.md)):
  Provide non-blocking `subagent.spawn` / `status` / `cancel` primitives (supporting Git `worktree` isolation for concurrent code edits and optional zero-context reviewer briefs) that log full transcripts to `state/subagents/<task_id>.jsonl`, push concise plain-text receipts (`priority: 20`) into the event queue, and destroy completed worker processes immediately.

---

## Phase 4: Smoke-Test & Show Real Output

Run concrete verification checks for every installed module and display the verbatim command outputs to the user:

- [ ] **Memory (`02`)**: `scripts/sync-prompt.sh` generates `AGENTS.md` cleanly and is idempotent on a second run; L1 append + FTS query and L2 in-place state card overwrite/recall both succeed.
- [ ] **Triggers (`03`)**: Piping `{"now":"...","slot":"...","state":null}` into `scripts/edge-watch.sh` records a baseline with `"ready":false`, returns `"ready":false` on an unchanged second run (0 tokens), and returns `"ready":true` with `payload.context` when the watched value changes.
- [ ] **Pulse (`04`)**: `pulse.md` parses cleanly with valid `YYYY-MM-DD` dates, and `scripts/self-wake` writes a valid `jobs/self-wake/job.json` (`"kind": "at"`) that fires and archives to `jobs/.trash/`.
- [ ] **Optional Modules (`01`, `05`, `06`, `07`, `08`)**: Demonstrate one end-to-end event round-trip for each enabled module (queue priority ordering, node `pull`/`act`, IM `peek`/`say`/`said`, `/api/status` + SSE stream, or async `subagent.spawn` callback receipt).
