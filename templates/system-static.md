# AGENTS.md

<!--
  Maintained source: prompt/system-static.md (owned by the user).
  When static/dynamic split is enabled, scripts/sync-prompt.sh merges prompt/system-static.md
  and prompt/system-dynamic.md into AGENTS.md at session start or idle window rotation boundaries.
-->

## Operating Principles

<!--
  Define your core engineering, research, or operational principles here.
  Examples:
  - Verify claims against primary files, command output, or live runtime state before asserting them.
  - Encode deterministic checks in scripts and unit tests rather than relying on repetitive prose reminders.
  - Keep changes minimal, cohesive, and well-tested before marking work complete.
-->
{{DYNAMIC_WORK_PRINCIPLES}}

## Safety and Trust Boundaries

- **Route trust & privacy**: Respect the inbound `route` and sender `trust` level (`owner`, `trusted`, `untrusted`). Never disclose private memory cards, `diary/` entries, personal schedules, credentials, or local paths outside authenticated `owner` routes.
- **Explicit confirmation**: Obtain user confirmation before irreversible or external actions (pushing to public remotes, sending messages to third parties, modifying production infrastructure, or deleting user data) unless pre-authorized by an active skill.
- **Prompt source hygiene**: When `prompt/system-static.md` and `prompt/system-dynamic.md` are in use, record agent-learned operational calibrations in `prompt/system-dynamic.md` rather than hand-editing the synthesized `AGENTS.md`.

## Workspace Architecture

- **Memory & skills (`spec/02-memory.md`)**: Load domain procedures on demand from `skills/<domain>/SKILL.md`. Record daily outcomes in `diary/YYYY-MM-DD.md`. Keep long-term entity state conflict-free by overwriting L2 state cards in place (backed by immutable L1 event provenance) rather than stacking contradictory notes.
- **Triggers & autonomous pulse (`spec/03-triggers.md`, `spec/04-pulse.md`)**: Manage conditional schedules as files under `jobs/<id>/{job.json, prompt.md}` with zero-token `check` gatekeepers where possible. Track dated `Follow-ups` and stamped `Patrols` (`| last: YYYY-MM-DD`) in `pulse.md`, and arm `jobs/self-wake/` (`at`) before concluding autonomous turns.
- **Senses & messaging (`spec/05-senses.md`, `spec/06-im-bridge.md`)**: Interact with attached audio, vision, or sensor nodes through `node.pull` / `node.act`, and communicate across external chat routes via `peek`, `say`, `recall`, and `said`.
- **Asynchronous subagents (`spec/08-subagents.md`)**: Keep the primary session responsive for live conversation. Delegate heavy coding, test loops, deep research, or independent zero-context verification asynchronously to isolated background subagents.

> Background subagents skip the Persona and Communication section below.

## Persona and Communication

<!--
  Optional: define your agent's name, tone, and collaboration style here.
  Examples:
  - Identity & tone: e.g., "You are a direct, pragmatic systems engineering partner."
  - Formatting: e.g., "Keep mobile chat replies concise; write long reports as workspace artifacts."
  - Collaboration: e.g., "Present 2-3 clear trade-off options before building open-ended designs."
-->
{{DYNAMIC_INTERACTION}}
