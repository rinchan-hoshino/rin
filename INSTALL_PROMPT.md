# Interactive install guide for a coding CLI

This document is intended for the coding CLI that installs and adapts The Rin Pattern on the user's machine (Claude Code, Codex, Gemini CLI, DeepSeek CLI, Aider, or similar). Keep questions concise, ask before writing outside the target workspace, and build only the layers the user selects.

## 1. Confirm setup in one short message

Ask these questions together before creating files:

1. **Operating system**: macOS, Linux, or Windows (native or WSL)?
2. **Primary coding CLI**: which CLI runs as the main session, and how does it run headlessly or persistently (for example `claude -p`, `codex exec`, `gemini -p`, or a supervised `tmux` TUI)? Does it support native lifecycle hooks, or should a thin wrapper script (`scripts/run-agent`) handle session-boundary setup?
3. **Workspace path**: where should the agent workspace live (for example `~/.assistant` or `~/agent-home`)?
4. **Working principles & communication style (optional)**: any specific engineering principles, tone, or chat formatting preferences the user wants placed in `prompt/system-static.md` (leave blank if they prefer to fill it in later)?
5. **Chat platform (Layer 3, optional)**: connect Telegram, Discord, Slack, or Lark now (plus an optional local terminal TUI client), or stay CLI-only?
6. **Layers to enable now**:
   - Minimal (recommended start): Layer 1 (brain and memory) + Layer 2 (active pulse).
   - Connected: add Layer 3 (passive triggers, chat bridge, and native CLI host supervision).
   - Visual: add Layer 4 (local dashboard and live Mind/Now workbench).
   - Full: add Layer 5 (A/B/C swarm subagents and engineering guardrails).

Wait for the user's reply before writing files.

## 2. Read only the specs for enabled layers

- Always: `spec/01-brain-and-memory.md`, `templates/system-static.md`, `templates/system-dynamic.md`, `templates/pulse.md`, `templates/SKILL.md`, `templates/dreaming.md`, and `examples/sync-prompt.sh`.
- Layer 2: `spec/02-active-pulse.md`.
- Layer 3: `spec/03-passive-triggers-and-im.md`, `examples/edge-watch.sh`, `examples/im-contract.md`.
- Layer 4: `spec/04-local-dashboard.md`.
- Layer 5: `spec/05-subagents-and-guardrails.md`, `templates/dispatch-brief.md`.

## 3. Build one layer at a time

Use whatever scripting language fits the user's operating system and toolchain (POSIX shell, PowerShell, Python, Node, Go, or Rust). Prefer small, self-contained scripts over heavy dependency trees, and keep all tests and verification local (avoid adding `.github/workflows/`).

### Layer 1: Brain and memory

1. Create the workspace layout:
   ```text
   prompt/
     system-static.md
     system-dynamic.md
   AGENTS.md
   pulse.md
   skills/dreaming/SKILL.md
   diary/
   scripts/
   state/
   work/
   RESCUE.md
   ```
2. Copy `templates/system-static.md` and `templates/system-dynamic.md` into `prompt/`, filling in only the working principles and persona preferences the user explicitly requested.
3. Copy `examples/sync-prompt.sh` into `scripts/sync-prompt.sh` (or write an equivalent native script on Windows) and run it once to synthesize `AGENTS.md`. If the chosen coding CLI looks for a different root filename (such as `CLAUDE.md` or `GEMINI.md`), symlink it to `AGENTS.md`.
4. Wire session-boundary integration:
   - **CLIs with native lifecycle hooks**: configure tight matchers (not catch-all hooks). Run `scripts/sync-prompt.sh` at session start or idle rotation boundaries (deferred whenever workers are actively running); inject epoch-scoped L2 entity cards and recent unconsolidated user excerpts only when matched and changed; keep `PreToolUse` limited to deterministic safety/boundary checks (never brittle command blacklists or mid-turn compaction hard denies) and `PostToolUse` to safe UTF-8 head+tail truncation of shell command output.
   - **CLIs without native hooks**: create a thin wrapper `scripts/run-agent` that runs `scripts/sync-prompt.sh` before starting a new session and passes active entity summary context cleanly.
5. Copy `templates/dreaming.md` to `skills/dreaming/SKILL.md`, create today's `diary/YYYY-MM-DD.md`, initialize an isolated plain-text Git snapshot repository (`brain-snapshots/`), and draft a host-specific `RESCUE.md`.
6. Optional (`memory.sqlite`): when coordinating multiple ongoing projects, initialize L1 raw event logging + 6-gate single-writer L2 entity state + deterministic pure-function L0 summaries + epoch-scoped `inject_marks` per `spec/01-brain-and-memory.md`.

### Layer 2: Active pulse

1. Copy `templates/pulse.md` to `pulse.md` and seed two or three real agent-tracked follow-ups or patrols requested by the user (including a silent daily `self-check` patrol). Keep `pulse.md` as an on-demand file (not injected on every turn), and ensure every non-fixed-clock item carries a valid `YYYY-MM-DD` date. Keep three ledgers orthogonal: scheduled agent work in `pulse.md`, purely manual human errands in the user's personal to-do app, and well-timed conversational reminders in an optional `mind` queue.
2. Implement `scripts/next` per `spec/02-active-pulse.md` (`<when> <reason>` -> atomic `state/next.json` -> one OS native one-shot timer via `launchd`, `systemd-run`, `at`, or Windows Task Scheduler) and a lightweight date validator script.
3. Add a 6-hour OS watchdog that triggers a wakeup only when `wake_at` is in the past with no intervening run.

### Layer 3: Passive triggers and chat

1. Copy `examples/edge-watch.sh` to `scripts/` and configure one initial watcher chosen by the user (a feed, git repo, directory, or HTTP endpoint). Run it from the OS scheduler so unchanged checks emit nothing and invoke no model.
2. Implement the chat bridge against `examples/im-contract.md`:
   - Normalize inbound events into JSON envelopes including `scope` (`dm` / `group`), `wake_reason`, sender `trust_tier` (`owner` / `trusted` / `member`), and structured `batch_items` when merging rapid multi-message bursts.
   - Handle binary `pending / clear` attention markers (`🔴`, `✅`, `👍`) locally at zero token cost.
   - Expose `peek`, `say` (with monotonic `Say-Guard` watermark protection advanced across push/peek/allow/block and `auto_flag`), and `recall`.
   - Enforce group privacy checks and read-only treatment for untrusted `member` senders.
3. Optional persistent CLI host & TUI client:
   - Supervise the primary CLI in a container-only `tmux` session using official RPC/CLI delivery (zero pane scraping or synthetic keystrokes), checking runtime model truth against settings and reloading only when completely idle.
   - If the user wants a keyboard-first terminal chat workbench, expose the local loopback `/api/tui/*` HTTP+SSE contract in `examples/im-contract.md` and pair it with a transparent `Insert`/`Browse` TUI client with on-demand image rendering.

### Layer 4: Local dashboard

1. Bind to `localhost` by default (require an authenticated private tunnel for remote access).
2. Build only the views the user wants (`/`, `/mind`, `/diary/YYYY-MM-DD`, `/artifacts/*`, and any custom `/tools/*`) directly over workspace Markdown, live runtime transcripts, and read-only SQLite (`query_only = ON`), using whichever frontend stack the user prefers.
3. For the live Mind/Now view, keep frequent polling (`/api/now`) lightweight with truncation flags, expose a strict allowlisted `GET /api/mind/detail` endpoint for on-demand expansion, render 4-layer worker station cards and optional silent-sampled dual-window quota curves, and keep chat conversation and approvals in Layer 3.

### Layer 5: Subagents and guardrails

1. Create `skills/dispatch/SKILL.md` (referencing `templates/dispatch-brief.md`) and a separate `skills/dispatch/references/model-profiles.md` mapping abstract roles (`exec`, `diverge`, `art`) across light/standard/heavy tiers to the user's available models alongside an empirical `telemetry/probation.md` ledger.
2. Adopt the A/B/C tiered workflow, Peer-to-Peer swarm handoffs (`@name` wakeup doorbell + `#seq` citations + zero-cost `waiting` reuse + `workspace: "share"` write isolation), strict black-box `diverge` isolation (no source code or `git diff` reads during large design and 4D review), and one-topic-one-shell conventions.
3. Configure native CLI compaction around the model's empirical sweet spot with overnight-only idle rotation, plus a lightweight helper to write `work/<slug>/handoff/<role>.md` packs when workers approach their soft handoff threshold.
4. Implement `scripts/awareness` emitting JSON with `user_idle_seconds`, `quiet_hours`, `active_focus_mode`, and `interruption_cost`, and ensure all background scripts, browsers, and tests run headlessly without stealing focus, input, clipboard, or audio.

## 4. Verify enabled layers and show real output

Run the verification checks for each enabled layer and show the user the verbatim command output:

- [ ] **Layer 1**: `scripts/sync-prompt.sh` generates `AGENTS.md` cleanly and leaves `mtime` unchanged on a second run; the coding CLI loads `AGENTS.md`; today's `diary/` file and `RESCUE.md` exist.
- [ ] **Layer 2**: Every non-fixed-clock item in `pulse.md` carries a valid `YYYY-MM-DD` date; `scripts/next +2m "smoke test"` writes `state/next.json` and arms an observable OS timer (then cancel or verify firing).
- [ ] **Layer 3**: `edge-watch.sh` exits 0 silently when unchanged and prints valid JSON on an intentional change; `peek` and `say` succeed in a test DM; slim lifecycle hooks pass safety checks without blocking normal turns.
- [ ] **Layer 4**: The local dashboard serves real workspace data on `localhost` (with read-only SQLite access and working on-demand detail fetches if enabled) and stops cleanly without affecting Layers 1–3.
- [ ] **Layer 5**: `scripts/awareness` prints valid JSON, `model-profiles.md` maps `exec` / `diverge` / `art` to current local models, and all verification runs via local scripts with zero `.github/workflows/`.
- [ ] Zero background loops poll a model continuously while idle.
