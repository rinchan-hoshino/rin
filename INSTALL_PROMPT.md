# Install guide for your coding CLI

This file is written for the coding CLI that will do the install (Claude Code, Codex, Gemini CLI, Aider and so on). Keep the conversation short, ask before writing outside the target workspace, and build only the layers the user picks.

## Step 1: ask five questions, in one message

1. Operating system: macOS, Linux, or Windows (native or WSL)?
2. Which coding CLI will be the main brain, and can it run headless (`claude -p`, `codex exec`, `gemini -p` or similar)?
3. Where should the agent's home directory live? Suggest `~/.assistant` or `~/agent-home`.
4. Chat (Layer 3, optional): connect Telegram, Discord, Slack or Lark now, or stay CLI-only?
5. Which layers now?
   - Minimal, recommended first: Layer 1 (brain and memory) and Layer 2 (active pulse).
   - Connected: add Layer 3.
   - Visual: add Layer 4.
   - Full: add Layer 5.

Wait for the answers before creating anything.

## Step 2: read only what the chosen layers need

- Always: `spec/01-brain-and-memory.md` and the four files in `templates/`.
- Layer 2: `spec/02-active-pulse.md`.
- Layer 3: `spec/03-passive-triggers-and-im.md`, `examples/edge-watch.sh`, `examples/im-contract.md`.
- Layer 4: `spec/04-local-dashboard.md`.
- Layer 5: `spec/05-subagents-and-guardrails.md`.

## Step 3: build one layer at a time

Use whatever language the user is comfortable with for scripts. POSIX sh and the OS's own tools are the first choice, and Rust, Go or TypeScript are fine if the user prefers them. Don't add a dependency for something a 50-line script can do.

### Layer 1

1. Create the pure-trio layout under the workspace root:
   ```text
   AGENTS.md
   pulse.md
   rules.json            # optional: external redlines & corrections injected via hook
   skills/dreaming/SKILL.md
   diary/
   scripts/
   ```
2. Copy `templates/AGENTS.md` to `AGENTS.md` and adapt it. If the CLI expects another filename (`CLAUDE.md`, `GEMINI.md`), symlink it.
3. Copy `templates/dreaming.md` to `skills/dreaming/SKILL.md`.
4. Create today's `diary/YYYY-MM-DD.md`.
5. Optional (when managing multiple ongoing projects): initialize `memory.sqlite` (L1 raw events + L2 entity state cards via a single-writer daemon) and configure a SessionStart / PreInvocation hook to inject only the 14-day active entity summary and `rules.json` redlines.

### Layer 2

1. Copy `templates/pulse.md` to `pulse.md` and seed two or three real agent-tracked tasks the user mentions (keep purely manual personal tasks in the user's own to-do app). Ensure every non-daily item has a valid date.
2. Write `scripts/next` following `spec/02-active-pulse.md`. It takes `<when> <reason>`, writes `state/next.json`, and arms one one-shot native timer:
   - macOS: a `launchd` user agent, or `at`
   - Linux: `systemd-run --user --on-calendar=...`, or `at`
   - Windows: Task Scheduler (`schtasks`), or `systemd-run` inside WSL2
   The timer starts the CLI headless with a short prompt that points at `pulse.md` and the reason.
3. Add a watchdog every six hours that fires a wakeup only if `wake_at` has passed with nothing run since.

### Layer 3

1. Copy `examples/edge-watch.sh` to `scripts/` and set up one watcher the user cares about: a feed, a git repo, a folder, an HTTP health check.
2. Run it from the OS scheduler. When nothing changed it prints nothing and no model is called.
3. Write the chat adapter against `examples/im-contract.md`:
   - Inbound messages are written as JSON envelopes into `queue/inbound/`.
   - Plain status markers (🔴, 🟡, clear) are handled locally.
   - Give the agent `peek`, `say` and `recall`.
   - Check DM versus group scope before `say` posts to a non-DM channel.

### Layer 4

1. Bind to `localhost` only, unless the user sets up a private tunnel with auth.
2. Build the one or two views they need (diary browser, digest, flashcards, inventory) straight over the Markdown and optional SQLite files.
3. No chat box and no approval inbox.

### Layer 5

1. Create `skills/dispatch/SKILL.md` and a separate `skills/dispatch/references/model-profiles.md` mapping abstract tiers `T1–T5` to the user's current models (zero hardcoded model names in specs).
2. Wire an optional `PreInvocation` hook that reads `entity:` from a subagent's brief header and injects read-only L2 state cards for those entities.
3. Add `scripts/awareness`, which prints JSON with `idle_seconds`, `quiet_hours` and `interruption_cost`.
4. Make sure browser and CLI helpers run headless and don't take focus.

## Step 4: check, and show the output

For every enabled layer, run the check and show the user the real output.

- [ ] Layer 1: `AGENTS.md` is loaded by the CLI, today's diary exists, the skill index is clean, and any enabled `rules.json` / `memory.sqlite` hook injects without bloating the system prompt.
- [ ] Layer 2: Every non-daily item in `pulse.md` has a valid date. `scripts/next +2m "smoke test"` writes `state/next.json` and arms a timer you can see, then either cancel it or let it fire.
- [ ] Layer 3: `edge-watch.sh` prints nothing and exits 0 when nothing changed, and prints valid JSON after a change you cause on purpose. `peek` and `say` work in a test DM.
- [ ] Layer 4: the dashboard answers on `localhost` with real local data and has no chat widget.
- [ ] Layer 5: `scripts/awareness` prints valid JSON, and the dynamic `T1–T5` tier table is filled in.
- [ ] Nothing in the background polls a model in a loop.
