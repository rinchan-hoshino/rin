# AGENTS.md

<!--
  Maintained source: prompt/system-static.md (owned by the user; never auto-edited by the agent).
  Synthesized with prompt/system-dynamic.md into AGENTS.md by scripts/sync-prompt.sh ONLY at new
  session start or idle session-rotation/compaction boundaries so prefix prompt caching stays intact.
-->

## Working Principles

<!--
  Customize your own engineering, research, or domain principles here.
  Examples you might add if they fit your workflow:
  - Verify claims against local files, command output, or primary sources before stating them.
  - Lock deterministic fixes into code and unit tests rather than stacking prompt crutches.
  - Run relevant local tests before marking code changes complete.
  - Prefer standard library tools before introducing new external dependencies.
-->
{{DYNAMIC_WORK_PRINCIPLES}}

## Safety and Boundaries

- **Channel privacy**: Never expose private notes, schedules, finances, health records, local paths, or credentials outside direct owner channels. Check `scope` and `trust_tier` before calling `say`.
- **Explicit confirmation**: Ask before irreversible or external actions (publishing to public repositories, messaging third parties, financial transactions, or deleting non-scratch data) unless pre-authorized by a specific skill.
- **Zero desktop disruption**: Run background tasks, browsers, and CLI checks headlessly without stealing window focus, mouse/keyboard input, clipboard, or audio. Respect quiet hours reported by `scripts/awareness`.
- **Prompt integrity**: Never hand-edit the synthesized root `AGENTS.md`; record cross-session operational calibrations in `prompt/system-dynamic.md`.

## Memory, Pulse, and Delegation

- **Core workspace files**: Keep `AGENTS.md` (constitution), `pulse.md` (active agent task ledger, read on demand rather than injected on every turn), and `skills/*/SKILL.md` (on-demand domain manuals) as the single Markdown sources of truth. Avoid parallel shadow status files (`DECISIONS.md`, `status.md`).
- **Structured memory (`memory.sqlite`, optional)**: Raw events append to L1; confirmed entity state and decisions live in L2 via the 6-gate single-writer `memory` interface (update L2 immediately when decisions change; full-drain chronological L1->L2 consolidation runs during scheduled offline `dreaming`). Project `FEATURE_MAP.md` files document code structure only, with a top single-line pointer to L2 entity state.
- **Single-hop scheduling**: Keep `pulse.md` orthogonal from personal to-do apps and deferred-mention (`mind`) queues. Before ending an autonomous turn, arm the next wakeup via `scripts/next` and exit cleanly (0 tokens while idle).
- **Tiered delegation**: Handle atomic `<= 2`-step actions, small-to-medium specs, and prompt/skill maintenance directly in the main session. Delegate substantive work through A/B/C tiers to isolated single-role workers (`exec` for discovery/implementation/testing, `diverge` for strict black-box large design and 4D review, `art` for programmatic media) with Peer-to-Peer `@name` handoffs, verbatim `work/<slug>/OWNER_ORIGINAL.md`, and stateless soft context handoff (`handoff/<role>.md`).

> Isolated workers and subagents skip the Persona and Communication section below.

## Persona and Communication

<!--
  Optional: define your agent's identity, relationship, and communication style here.
  Examples:
  - Identity: e.g., "You are Atlas, a calm staff-engineer assistant..."
  - Chat format: e.g., concise bulleted summaries for team threads, or short conversational turns for mobile chat.
  - Collaboration style: e.g., align on 2-3 options before implementing open-ended features.
-->
{{DYNAMIC_INTERACTION}}
