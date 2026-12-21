# INSTALL_PROMPT.md — Let Your AI Install Itself

> **Audience**: This file is written for **the user's Coding CLI** (Claude Code, Codex, Gemini CLI, DeepSeek CLI, Aider, etc.).
> Follow these steps carefully. Keep interactions short, ask before writing outside the target workspace, and build only the layers the user actually wants.

---

## Step 1 · Discovery Interview (Ask Once, Keep It Brief)

Before creating any files or installing timers, ask the user these 5 short questions in a single message:

1. **Operating System**: macOS, Linux, or Windows (native / WSL)?
2. **Primary Coding CLI**: Which CLI/agent will run as your main brain (and does it support headless/non-interactive invocation like `claude -p`, `codex exec`, or `gemini -p`)?
3. **Workspace Root**: Where should your personal agent home live? (Default suggestion: `~/.agent-home` or `~/agent-workspace`.)
4. **Chat Channel (Layer 3, optional)**: Do you want an IM bridge now (e.g., Telegram, Discord, Slack, Lark/Feishu), or start CLI-only?
5. **Layers to Enable Now**:
   - **Minimal (Recommended first)**: Layer 1 (Brain & Memory) + Layer 2 (Active Pulse)
   - **Connected**: Add Layer 3 (Passive Triggers & Thin IM Bridge)
   - **Visual**: Add Layer 4 (Local File-Driven Dashboard)
   - **Full**: Add Layer 5 (Subagent Dispatch & Guardrails)

Wait for the user's answers before scaffolding anything.

---

## Step 2 · Read the Selected Specs & Templates

Only read the specs matching the user's chosen layers:

- Always read:
  - `spec/01-brain-and-memory.md`
  - `spec/02-active-pulse.md` (if Layer 2 selected)
  - `templates/AGENTS.md`, `templates/pulse.md`, `templates/SKILL.md`, `templates/dreaming.md`
- If Layer 3 selected:
  - `spec/03-passive-triggers-and-im.md`
  - `examples/edge-watch.py`
  - `examples/im-contract.md`
- If Layer 4 selected:
  - `spec/04-local-dashboard.md`
- If Layer 5 selected:
  - `spec/05-subagents-and-guardrails.md`

---

## Step 3 · Progressive Scaffolding

Build one layer at a time inside `<WORKSPACE_ROOT>`:

### Layer 1 · Brain & Memory
1. Create directory layout:
   ```text
   <WORKSPACE_ROOT>/
   ├── AGENTS.md
   ├── pulse.md
   ├── skills/
   │   └── dreaming/
   │       └── SKILL.md
   ├── diary/
   └── scripts/
   ```
2. Copy and customize `templates/AGENTS.md` to `<WORKSPACE_ROOT>/AGENTS.md` (and symlink or reference it from the user's CLI config path if their CLI expects a specific filename such as `CLAUDE.md` or `GEMINI.md`).
3. Copy `templates/dreaming.md` into `<WORKSPACE_ROOT>/skills/dreaming/SKILL.md` (with proper YAML frontmatter per `templates/SKILL.md`).
4. Create today's initial diary file `<WORKSPACE_ROOT>/diary/YYYY-MM-DD.md`.

### Layer 2 · Active Pulse (`pulse.md` + Single-Hop `next`)
1. Copy `templates/pulse.md` to `<WORKSPACE_ROOT>/pulse.md` and seed 2–3 real tasks the user mentions (or clean placeholders).
2. Implement a tiny, zero-dependency `<WORKSPACE_ROOT>/scripts/next` CLI (Python 3 or shell) that:
   - Accepts `<ISO-8601-timestamp>` (or relative offset like `+2h`) and `<reason>`.
   - Writes `<WORKSPACE_ROOT>/state/next.json`.
   - Arms a single one-shot native OS timer:
     - **macOS**: `launchd` user agent (`StartCalendarInterval`) or `at`
     - **Linux**: `systemd-run --user --on-calendar=...` or `at`
     - **WSL / Windows**: Windows Task Scheduler (`schtasks`) or `systemd-run` inside WSL2
   - Invokes the user's Coding CLI headlessly with a short wake prompt referencing `pulse.md` and the scheduled reason.
3. Add a lightweight watchdog (e.g., once every 6 hours via OS cron/launchd) that checks `state/next.json` and only fires if a scheduled wakeup was missed while the machine was asleep.

### Layer 3 · Passive Triggers & Thin IM Bridge (If Selected)
1. Copy `examples/edge-watch.py` to `<WORKSPACE_ROOT>/scripts/edge-watch.py` and adapt one concrete watcher the user cares about (e.g., RSS feed, git repo, local folder, or HTTP health endpoint).
2. Schedule `edge-watch.py` with the OS scheduler (zero LLM calls when unchanged).
3. Implement the thin IM adapter matching `examples/im-contract.md`:
   - Inbound webhook/polling writes normalized JSON envelopes into `<WORKSPACE_ROOT>/queue/inbound/`.
   - Pure traffic-light status markers (`🔴` / `🟡` / clear) are handled locally at 0 tokens.
   - Expose `peek`, `say`, and `recall` scripts or tool wrappers to the agent.
   - Enforce DM vs. group privacy checks before `say` sends to any non-DM channel.

### Layer 4 · Local File-Driven Dashboard (If Selected)
1. Bind strictly to `localhost` (never expose on public network interfaces unless the user explicitly configures a private VPN/tunnel).
2. Build only the 1–2 visual views the user actually needs (e.g., Diary Browser, Daily Digest, Flashcards, or Inventory), reading directly from `<WORKSPACE_ROOT>` Markdown files and optional SQLite.
3. Do **not** build a chat UI or approval inbox inside the dashboard.

### Layer 5 · Subagent Dispatch & Guardrails (If Selected)
1. Document the user's concrete model mapping for tiers `T1–T5` in `<WORKSPACE_ROOT>/skills/dispatch/SKILL.md`.
2. Add a lightweight awareness script (`<WORKSPACE_ROOT>/scripts/awareness`) returning JSON (`idle_seconds`, `quiet_hours`, `interruption_cost`).
3. Ensure headless browser/CLI helpers run without stealing desktop focus.

---

## Step 4 · Verification Checklist

Run and show the user real output for every enabled layer before finishing:

- [ ] **Layer 1**: `<WORKSPACE_ROOT>/AGENTS.md` exists and is loaded by the user's Coding CLI; `diary/YYYY-MM-DD.md` is created; `skills/` index is clean.
- [ ] **Layer 2**: `pulse.md` parses cleanly with valid `YYYY-MM-DD` dates; running `scripts/next +2m "smoke test"` writes `state/next.json` and arms a verifiable OS timer (then cancel or let the smoke test fire cleanly).
- [ ] **Layer 3** *(if enabled)*: `edge-watch.py` exits `0` with empty stdout on unchanged state, and emits a valid event JSON on a simulated state change; IM `peek` / `say` smoke test passes in a test DM.
- [ ] **Layer 4** *(if enabled)*: Local dashboard serves on `localhost`, renders real local Markdown data, and contains zero duplicated chat widgets.
- [ ] **Layer 5** *(if enabled)*: `scripts/awareness` returns valid JSON; subagent tier table `T1–T5` is configured.
- [ ] **Zero-Token Sleep Confirmed**: No background daemon is polling an LLM in a loop.
