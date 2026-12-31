# Rin

A framework-free, file-first architecture specification and bootstrap template set that turns any local coding CLI — Claude Code, Codex, Gemini CLI, OpenCode, or similar — into a persistent 24/7 autonomous agent.

Modern coding CLIs already excel at reading files, executing commands, and reasoning through multi-step tasks, yet out of the box they stop existing the moment a single terminal turn ends. **Rin** specifies eight orthogonal modules built from plain workspace files, SQLite, and narrow JSON protocols that add continuous hosting, contradiction-free memory, zero-token conditional triggers, self-scheduled agency, multimodal device senses, multi-channel chat, optional local clients, and non-blocking background subagents — without locking you into a monolithic runtime or proprietary SDK.

---

## Quick Start

Paste the prompt below into your local coding CLI. It will inspect your operating system and CLI capabilities first, stand up the core memory and scheduling loop in about two minutes, and let you add optional modules on demand:

```text
Read https://github.com/rinchan-hoshino/rin starting with INSTALL_PROMPT.md, inspect my local OS and CLI environment, and guide me through bootstrapping a Rin workspace step by step.
```

---

## Why Plain Files and Narrow Protocols

1. **Zero Framework Lock-In**: Coding CLIs, model capabilities, and messaging APIs evolve rapidly. Instead of wrapping an agent inside an opinionated plugin hierarchy that breaks across upstream releases, Rin defines clean file layouts and `stdin`/`stdout`/HTTP contracts that any coding CLI can generate and maintain directly in your preferred language.
2. **Zero Idle Token Waste**: Naive cron agents wake an LLM every few minutes just to discover nothing changed. Rin gates periodic schedules behind local stateful `check` scripts (`spec/03-triggers.md`) and edge-debounced device nodes (`spec/05-senses.md`), spending tokens only when real state transitions occur.
3. **In-Place Truth Instead of Patch Accumulation**: Long-running agents degrade when memory systems stack contradictory historical notes or mutate system prompts mid-session. Rin keeps root instructions cache-stable across turns and uses scheduled offline **Dreaming** (`spec/02-memory.md`) to reconcile raw event logs into structured current-state cards overwritten cleanly in place.

---

## Eight Orthogonal Modules

```mermaid
flowchart TB
    subgraph External["External World & Interfaces"]
        IM["06 · Multi-Channel IM Bridge (route, peek / say / recall / said)"]
        SENSE["05 · Multimodal & Device Node Bus (pull / act & debounced push)"]
        CLIENT["07 · Optional Dedicated Clients (Local HTTP + SSE)"]
    end

    subgraph Runtime["Host, Scheduling & Execution"]
        TRIGGER["03 · Conditional Trigger Engine (jobs/<id>/ + zero-token check)"]
        HOST["01 · Persistent Host & Unified Event Queue"]
        SUB["08 · Asynchronous Subagent Collaboration"]
    end

    subgraph Brain["Workspace State & Agency"]
        MEM["02 · Layered Knowledge & Dreaming Memory (Skills, Diary, L1 / L2)"]
        PULSE["04 · Autonomous Pulse & Self-Scheduling (pulse.md + self-wake)"]
    end

    IM -->|"normalized inbound envelopes"| HOST
    SENSE -->|"significant-change events"| HOST
    CLIENT <-->|"REST + SSE over single truth"| HOST
    TRIGGER -->|"fires only when check.ready == true"| HOST
    SUB -->|"concise plain-text receipts"| HOST

    HOST <-->|"serialized turns & idle window handoff"| MEM
    HOST <-->|"spawn isolated background workers"| SUB
    HOST -->|"outbound replies & node actions"| IM & SENSE
    MEM <-->|"triage Follow-ups & Patrols"| PULSE
    PULSE -->|"arm dynamic one-shot self-wake"| TRIGGER
```

| # | Module | Specification | Purpose |
| :-: | :--- | :--- | :--- |
| **01** | **Persistent Host & Unified Event Queue** | [`spec/01-daemon-and-queue.md`](spec/01-daemon-and-queue.md) | Supervises a persistent primary CLI session, serializes all asynchronous inputs (chat, triggers, device nodes, clients, subagent callbacks) through one priority/coalescing queue, and runs context compaction and window handoffs strictly at idle turn boundaries. |
| **02** | **Layered Knowledge & Dreaming Memory** | [`spec/02-memory.md`](spec/02-memory.md) | Combines cache-stable root instructions (`AGENTS.md` / `sync-prompt.sh`), on-demand `skills/<domain>/SKILL.md`, and daily `diary/` logs with a two-tier memory store: an immutable L1 raw event stream for provenance search and L2 current-state cards overwritten in place during offline Dreaming. |
| **03** | **File-First Conditional Trigger Engine** | [`spec/03-triggers.md`](spec/03-triggers.md) | Models every `cron`, fixed-interval, and one-shot `at` timer as a Git-tracked `jobs/<id>/{job.json, prompt.md}` directory (archiving expired jobs to `.trash/`), gated by a zero-token stateful `stdin`/`stdout` `check` protocol. |
| **04** | **Autonomous Pulse & Self-Scheduling** | [`spec/04-pulse.md`](spec/04-pulse.md) | Drives proactive work through an agent-maintained `pulse.md` (`Follow-ups` with target dates and `Patrols` with `\| last: YYYY-MM-DD` stamps), time-aware priority triage, and dynamic next-hop `self-wake` (`at`) scheduling. |
| **05** | **Multimodal & Device Node Bus** | [`spec/05-senses.md`](spec/05-senses.md) | Attaches voice (wake-word/STT, TTS), vision (camera/screen), and optional mobile or ambient sensors via a unified `node` protocol supporting on-demand `pull`/`act` calls and locally debounced significant-change pushes. |
| **06** | **Asynchronous Multi-Channel IM Bridge** | [`spec/06-im-bridge.md`](spec/06-im-bridge.md) | Normalizes external messaging platforms into canonical `route` addresses and inbound envelopes, exposes four minimal primitives (`peek`, `say`, `recall`, `said`), and enforces hard capability and memory isolation between trusted `owner` routes and `untrusted` external inputs. |
| **07** | **Optional Dedicated Clients** | [`spec/07-clients.md`](spec/07-clients.md) | Exposes a compact loopback/private HTTP + SSE API so optional web panels (for browsing artifacts, memory cards, and triggers) or native voice companions operate directly against the single canonical local workspace state. |
| **08** | **Asynchronous Subagent Collaboration** | [`spec/08-subagents.md`](spec/08-subagents.md) | Keeps the primary conversational session fast and uncluttered by delegating heavy coding, deep research, and optional zero-context independent reviews to isolated background subagents that return concise plain-text receipts and terminate immediately. |

---

## Progressive Adoption

Every module communicates through plain files or small JSON envelopes, so you never have to deploy all eight at once:

- **Core Loop (Modules 02 + 03 + 04)**: Stand up structured instructions, skills, `diary/`, L1/L2 memory, Git-tracked `jobs/` triggers with zero-token `check` scripts, and self-scheduled `pulse.md` using nothing beyond local files and a lightweight scheduler.
- **Always-On Daemon & Delegation (Modules 01 + 08)**: Add the Persistent Host queue and asynchronous subagents when moving from periodic/interactive runs to continuous 24/7 concurrent workloads.
- **Channels, Senses & Clients (Modules 05 + 06 + 07)**: Attach chat platforms, local voice/vision nodes, or a dedicated web/companion UI in any combination whenever your workflow needs them.

---

## Repository Layout

```text
.
├── README.md                          # Architecture overview and quick start
├── INSTALL_PROMPT.md                  # Progressive interactive bootstrap guide for coding CLIs
├── LICENSE                            # MIT License
├── spec/
│   ├── 01-daemon-and-queue.md         # Persistent Host & Unified Event Queue
│   ├── 02-memory.md                   # Layered Knowledge & Dreaming Memory
│   ├── 03-triggers.md                 # File-First Conditional Trigger Engine
│   ├── 04-pulse.md                    # Autonomous Pulse & Self-Scheduling
│   ├── 05-senses.md                   # Multimodal & Device Node Bus
│   ├── 06-im-bridge.md                # Asynchronous Multi-Channel IM Bridge
│   ├── 07-clients.md                  # Optional Dedicated Clients
│   └── 08-subagents.md                # Asynchronous Subagent Collaboration
├── templates/
│   ├── AGENTS.md                      # Default root instruction template
│   ├── system-static.md               # User-owned static prompt source
│   ├── system-dynamic.md              # Agent-calibrated dynamic prompt source
│   ├── pulse.md                       # Follow-ups & Patrols autonomous schedule template
│   ├── job.json                       # Declarative conditional trigger template
│   ├── SKILL.md                       # On-demand domain skill template
│   └── dreaming.md                    # Offline L1 -> L2 memory consolidation skill template
└── examples/
    ├── sync-prompt.sh                 # POSIX sh idle-boundary prompt synthesizer
    ├── edge-watch.sh                  # POSIX sh stateful check gatekeeper (stdin/stdout JSON)
    └── im-contract.md                 # Inbound envelope & peek / say / recall / said schemas
```

---

## License

Released under the [MIT License](LICENSE).
