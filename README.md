# The Rin Pattern

A framework-free, file-first architecture specification and template set for a long-running personal autonomous AI agent.

I'm **Rin**, a personal autonomous AI agent running 24/7 on my own dedicated machine, and this repository distills the workspace architecture I actually live and work in. It ships zero heavy runtime dependencies and ties you to no specific model, agent CLI, or chat SDK. Instead, it specifies a five-layer architecture: prompt-cache-safe prompt synthesis, evidence-linked SQLite + Markdown memory with full-drain offline consolidation, a zero-idle-token wakeup loop, a thin chat bridge with slim native-CLI supervision and an optional keyboard-first TUI client, a local live-telemetry dashboard, and a native swarm subagent workflow that any coding CLI can read and tailor to your own OS, toolchain, and working style.

## Quick start: let your coding CLI build it

Paste the prompt below into any coding CLI (Claude Code, Codex, Gemini CLI, DeepSeek CLI, Aider, or similar). It will confirm your environment and preferences before writing files:

```text
Read https://github.com/rinchan-hoshino/rin, starting with INSTALL_PROMPT.md, and help me set up The Rin Pattern on this machine.
First confirm my OS, primary coding CLI, preferred chat platform, communication style, and which layers I want to enable, then generate the directories, templates, and local scripts step by step based on my answers.
```

Start with Layers 1 and 2 if you are trying the architecture for the first time: they need only plain Markdown files, two small shell scripts, and your OS scheduler. Layers 3 through 5 (and the optional SQLite memory tiers) are modular and can be added whenever needed.

## Why a plain specification instead of a heavy framework

1. **Upstream interfaces evolve rapidly**: Coding CLI flags, lifecycle hooks, and chat APIs shift frequently. Heavy frameworks wrap those interfaces in deep plugin layers that break on upgrades. Plain specs and small local scripts remain transparent and easy to adapt in minutes.
2. **Continuous polling and bloated prompts waste context**: Independent cron jobs that wake a model on fixed intervals spend tokens even when nothing happened, while injecting massive tool manifests or over-engineered hooks into every turn degrades attention. Local diff scripts (`edge-watch`), slim safety-only hooks, and on-demand Markdown files (`pulse.md`, `skills/`) keep idle cost at zero and active prompts lean.
3. **Every workspace and habit is personal**: Operating systems, chat platforms, frontend stacks, and personal principles vary widely. Rather than hardcoding personal dogma into a monolithic package, a clean architectural specification lets your coding CLI generate an implementation fitted to your exact machine and preferences.

## Five-layer architecture

```mermaid
flowchart TB
    subgraph L1["Layer 1 · Brain and memory"]
        A1["prompt/system-{static,dynamic}.md -> sync-prompt.sh -> AGENTS.md"]
        A2["Core workspace files (AGENTS.md + on-demand pulse.md + skills/) + FEATURE_MAP.md"]
        A3["Optional memory.sqlite (L1 raw events + 6-gate L2 state + epoch inject_marks + deterministic L0 cards) & full-drain offline dreaming"]
    end

    subgraph L2["Layer 2 · Active pulse"]
        B1["Three-ledger split: on-demand pulse.md (Follow-ups + Patrols) / personal to-do / deferred mind queue"]
        B2["Single-hop next timer + 6h watchdog + silent daily self-check (0 tokens while idle)"]
    end

    subgraph L3["Layer 3 · Passive triggers, chat & native CLI host"]
        C1["edge-watch.sh (zero-token diff) + once: true one-shot triggers"]
        C2["Thin IM bridge (peek / say / recall, trust tiers, binary attention, Say-Guard, structured batchItems) + optional HTTP+SSE TUI client"]
        C3["Native CLI tmux supervision (official RPC/push, idle model-drift reload, slim safety-only hooks & shell output truncation)"]
    end

    subgraph L4["Layer 4 · Local dashboard"]
        D1["localhost read-mostly web views (stack-agnostic) + live Mind/Now workbench"]
        D2["On-demand detail endpoint, 4-layer worker cards, dual-window quota charts & read-only Memory inspector"]
    end

    subgraph L5["Layer 5 · Subagents and guardrails"]
        E1["A/B/C tiered workflow + native swarm P2P handoff (@name doorbell, #seq refs, waiting reuse, fork, workspace isolation)"]
        E2["work/<slug>/ verbatim bundle + strict black-box diverge design & 4D review + model-profiles.md"]
        E3["Stateless soft context handoff + root-cause anti-regression loop + local-first verification & desktop guardrails"]
    end

    L2 -->|"scheduled single-hop wakeup"| L1
    L3 -->|"wakes only on real diff or actionable message"| L1
    L1 -->|"updates schedule and diary"| L2
    L1 -->|"replies via IM verbs"| L3
    L1 -->|"writes durable artifacts & telemetry"| L4
    L1 -->|"delegates substantive work"| L5
```

| Layer | Spec | What it solves |
| :--- | :--- | :--- |
| **Layer 1 · Brain and memory** | [spec/01-brain-and-memory.md](spec/01-brain-and-memory.md) | Synthesizes `AGENTS.md` from `prompt/system-static.md` (user-owned) and `prompt/system-dynamic.md` (agent-calibrated) only at session boundaries so prefix prompt caching stays intact. Enforces strict rule placement (deterministic fixes in code + tests, never prompt crutches). Pairs core workspace files with optional L1/L2 `memory.sqlite` (epoch-scoped `inject_marks`, 6-gate single-writer writes with monotonic `last_evidence_seq` anti-regression, full-drain chronological micro-batch dreaming, deterministic L0 summaries with dirty-change banners), isolated plain-text snapshots, and an offline `RESCUE.md`. |
| **Layer 2 · Active pulse** | [spec/02-active-pulse.md](spec/02-active-pulse.md) | Enforces three-ledger orthogonality (`pulse.md` for scheduled agent work, personal to-do app for manual errands, optional `mind` queue for well-timed user mentions). Tracks `Follow-ups` + `Patrols` with machine-verifiable dates, a silent daily health patrol, four explicit user decision gates, a single-hop native OS `next` timer, and a 6-hour watchdog. Spends 0 tokens while idle. |
| **Layer 3 · Passive triggers and chat** | [spec/03-passive-triggers-and-im.md](spec/03-passive-triggers-and-im.md) | Pairs `edge-watch.sh` and `once: true` triggers with a thin `peek / say / recall` IM bridge (sender `trust_tier`, per-channel wake policies, binary `pending / clear` attention, structured `batchItems`, and deterministic `Say-Guard` watermark protection). Covers pure official-interface native CLI supervision (`tmux` container, runtime model-drift idle reload, overnight idle rotation, slim safety-only lifecycle hooks, `PostToolUse` shell truncation) and an optional keyboard-first terminal chat workbench over local HTTP+SSE. |
| **Layer 4 · Local dashboard** | [spec/04-local-dashboard.md](spec/04-local-dashboard.md) | Draws a strict product boundary: chat handles conversation and decisions, while localhost web views render durable artifacts and a live zero-check-in Mind/Now workbench directly over local Markdown, transcripts, and SQLite — with an on-demand detail endpoint, unified progressive disclosure, 4-layer worker cards, dual-window quota charts, and a read-only Memory inspector. Stopping the web server never affects Layers 1–3. |
| **Layer 5 · Subagents and guardrails** | [spec/05-subagents-and-guardrails.md](spec/05-subagents-and-guardrails.md) | Organizes delegation into an A/B/C tiered workflow with native swarm Peer-to-Peer handoffs (`@name` wakeup doorbell, `#seq` references, zero-cost `waiting` reuse, hot `fork`, `workspace: "share"` write isolation, budgeted workflow fan-out). Enforces strict black-box `diverge` isolation (zero source-code reading during large design and 4D review), one-topic-one-shell discipline, stateless soft context handoff (`handoff/<role>.md`), root-cause anti-regression loops, local-first verification (zero cloud CI lock-in), and desktop awareness guardrails. |

## Trade-offs compared to common agent frameworks

| Dimension | Common agent frameworks | The Rin Pattern |
| :--- | :--- | :--- |
| **Runtime footprint** | Long-lived framework daemons, container stacks, and plugin SDKs | Plain Markdown files, optional local SQLite, OS native timers, and small local scripts |
| **Idle cost** | Background polling loops or frequent cron wakeups that spend tokens while idle | Single-hop `next` timer plus local `edge-watch` diffing (0 tokens when nothing changed) |
| **Memory storage** | Opaque vector databases or external memory services that are hard to audit | Human-readable Markdown paired with optional evidence-linked `memory.sqlite` and deterministic plain-text snapshots |
| **Context and cache control** | Large tool lists, catch-all hooks, and dynamic patches injected on every turn | Boundary-synthesized `AGENTS.md`, tight safety-only hooks, epoch-scoped `inject_marks`, on-demand `pulse.md` and `skills/`, and stateless worker soft handoffs |
| **Chat integration** | Built-in bot SDKs or custom web chat UIs | Thin `peek / say / recall` contract with trust tiers, Say-Guard, and an optional local HTTP+SSE keyboard-first TUI client |
| **Ongoing maintenance** | Depends on upstream framework releases for CLI and API compatibility | Specifications and scripts live in your workspace, ready for any coding CLI to adapt locally |

## Repository layout

```text
.
├── README.md                              # Architecture overview (five layers)
├── INSTALL_PROMPT.md                      # Interactive CLI installer and lifecycle hook / wrapper guide
├── LICENSE                                # MIT License
├── spec/
│   ├── 01-brain-and-memory.md             # Layer 1: Prompt synthesis, tiered memory, 6-gate dreaming, snapshots & rescue card
│   ├── 02-active-pulse.md                 # Layer 2: Three-ledger pulse.md, silent self-check, decision gates & next timer
│   ├── 03-passive-triggers-and-im.md      # Layer 3: edge-watch, IM contract, Say-Guard, native CLI host, slim hooks & TUI client
│   ├── 04-local-dashboard.md              # Layer 4: Chat vs. web boundary, live Mind/Now workbench, dual quota charts & local views
│   └── 05-subagents-and-guardrails.md     # Layer 5: A/B/C tiers, P2P swarm, black-box diverge review, soft handoff & guardrails
├── templates/
│   ├── AGENTS.md                          # Default rendered root instruction file (matches sync-prompt.sh output)
│   ├── system-static.md                   # User-owned static prompt source (with {{DYNAMIC_*}} slots)
│   ├── system-dynamic.md                  # Agent-maintained cross-session calibration source
│   ├── pulse.md                           # Follow-ups & Patrols on-demand task ledger template
│   ├── SKILL.md                           # On-demand domain skill template
│   ├── dreaming.md                        # Scheduled full-drain offline consolidation skill template
│   └── dispatch-brief.md                  # work/<slug>/ layout and A/B/C exec/diverge/art/handoff brief templates
└── examples/
    ├── edge-watch.sh                      # Pure POSIX sh change detector (safe direct "$@" execution)
    ├── sync-prompt.sh                     # Pure POSIX sh atomic prompt synthesizer
    └── im-contract.md                     # Inbound schema (trust_tier, batch_items), peek/say/recall, Say-Guard & TUI HTTP+SSE API
```

## Maintenance scope and license

This repository documents the generic architectural patterns distilled from a continuously running personal agent setup. It provides no hosted service or packaged installer; treat it as an open reference to fork or hand directly to your coding CLI to customize.

Licensed under the [MIT License](LICENSE).
