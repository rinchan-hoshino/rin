[English](README.md) | [简体中文](README.zh-CN.md)

# The Rin Pattern

**A zero-framework, file-first architecture blueprint for personal autonomous AI agents.**

No `package.json`. No Docker Compose. No 50,000-line runtime lock-in. Just 5 plain-text protocol specs, ready-to-use Markdown templates, and minimal standard-library reference scripts—designed to be handed directly to your own Coding CLI so your AI builds and maintains its own home on your machine.

---

## Why Not Another 50k-Line Agent Framework?

Most personal agent frameworks fail in long-term daily use for the same three reasons:

1. **Dependency & abstraction rot**: Heavy runtimes wrap fast-moving LLM CLIs and chat APIs behind rigid plugins that break every month.
2. **Token burn & cron spam**: Dozens of blind polling loops and bloated system prompts burn context and quota even when nothing is happening.
3. **Environment mismatch**: Your OS, file layout, chat app, and daily workflow are unique. A monolithic framework forces you to fight its assumptions.

**The Rin Pattern** flips the model: instead of shipping a fragile runtime, it ships **a battle-tested operating protocol**. Your Coding CLI (Claude Code, Codex, Gemini CLI, DeepSeek CLI, Aider, etc.) reads the specs and scaffolds the exact subset you need using native OS tools.

---

## Quick Start · Let Your AI Install Itself

Paste this prompt directly into your Coding CLI (or clone the repository and point it at your local copy):

```text
Read https://github.com/rinchan-hoshino/rin (start with INSTALL_PROMPT.md) and help me set up The Rin Pattern on my machine.
Ask me a few quick questions about my OS, primary CLI, chat app, and desired layers first,
then scaffold only what I need step by step.
```

You can start with **Layer 1 + Layer 2** in 5 minutes using only Markdown files and your OS scheduler, then add Layers 3–5 whenever you want.

---

## 5-Layer Architecture

```mermaid
flowchart TB
    subgraph L1["Layer 1 · Brain & Memory"]
        A1["AGENTS.md (Constitution)"]
        A2["skills/*/SKILL.md (On-Demand Index)"]
        A3["diary/YYYY-MM-DD.md + Nightly Dreaming"]
    end

    subgraph L2["Layer 2 · Active Pulse"]
        B1["pulse.md (Q1–Q4 Ledger)"]
        B2["Single-Hop next Scheduler (0-Token Sleep)"]
    end

    subgraph L3["Layer 3 · Passive Triggers & Thin IM"]
        C1["edge-watch (Local 0-Token Diff)"]
        C2["once: true Conditional Triggers"]
        C3["Thin IM Bridge (peek / say / recall + Traffic Lights)"]
    end

    subgraph L4["Layer 4 · Local File-Driven Dashboard"]
        D1["Read-Mostly Local Web Views"]
        D2["Markdown + SQLite Single Source of Truth"]
    end

    subgraph L5["Layer 5 · Subagents & Guardrails"]
        E1["Thin Coordinator + T1–T5 Routing"]
        E2["Design -> Implement -> Blind QA"]
        E3["Awareness Snapshot & Safety Guardrails"]
    end

    L2 -->|"Wakes agent on schedule"| L1
    L3 -->|"Injects real state transitions & messages"| L1
    L1 -->|"Reads & updates tasks / logs"| L2
    L1 -->|"Replies via IM primitives"| L3
    L1 -->|"Writes persistent artifacts"| L4
    L1 -->|"Dispatches heavy work"| L5
```

---

## The 5 Layers

| Layer | Spec | What It Solves |
| :--- | :--- | :--- |
| **Layer 1 · Brain & Memory** | [spec/01-brain-and-memory.md](spec/01-brain-and-memory.md) | `AGENTS.md` constitution, on-demand `SKILL.md` loading to prevent context bloat, daily append-only `diary/`, and nightly offline `Dreaming` consolidation. |
| **Layer 2 · Active Pulse** | [spec/02-active-pulse.md](spec/02-active-pulse.md) | Eisenhower 4-quadrant `pulse.md` ledger with machine-verifiable dates + single-hop `next` biological clock that sleeps at **0 tokens** between wakeups. |
| **Layer 3 · Passive Triggers & IM** | [spec/03-passive-triggers-and-im.md](spec/03-passive-triggers-and-im.md) | Zero-token local `edge-watch` diffing, auto-disarming `once: true` triggers, platform-agnostic `peek / say / recall` IM bridge, traffic-light channel states, and strict DM/group privacy walls. |
| **Layer 4 · Local Dashboard** | [spec/04-local-dashboard.md](spec/04-local-dashboard.md) | Clean product boundary: chat and decisions stay in IM; the local dashboard only renders persistent visual artifacts (digests, flashcards, archives, inventory) from local Markdown & SQLite. |
| **Layer 5 · Subagents & Guardrails** | [spec/05-subagents-and-guardrails.md](spec/05-subagents-and-guardrails.md) | Thin main session, dual-track execution (`Design -> Implement -> Zero-Context Blind QA`), vendor-neutral `T1–T5` tier routing, human-awareness snapshots, and anti-focus-stealing guardrails. |

---

## Traditional Agent Frameworks vs. The Rin Pattern

| Dimension | Traditional Agent Frameworks | The Rin Pattern |
| :--- | :--- | :--- |
| **Runtime Footprint** | Heavy Node/Python server, Docker, plugin SDKs | Plain Markdown + OS scheduler + tiny stdlib scripts |
| **Idle Cost** | Continuous daemons & overlapping cron prompts | **0 tokens** during sleep via single-hop `next` & `edge-watch` |
| **Memory Model** | Opaque vector DBs that drift and hallucinate | Human-readable Git-friendly Markdown + nightly `Dreaming` |
| **Context Hygiene** | Giant static prompts & tool dumps | Lazy-loaded `SKILL.md` index + thin coordinator delegation |
| **Chat Integration** | Tightly coupled bot frameworks & custom web chats | Thin `peek / say / recall` contract in your existing IM app |
| **Maintainability** | Wait for upstream maintainers to fix breaking APIs | Your own Coding CLI adapts and maintains your local setup |

---

## Core Philosophy

- **Anti-Entropy**: Actively prune stale notes, dead scripts, and one-off patches. Keep files, rules, and code ordered and non-redundant.
- **KISS (Keep It Simple, Stupid)**: Prefer a 60-line standard-library script and a Markdown file over a distributed message bus.
- **First Principles**: Solve structural causes instead of stacking prompt bandages.
- **Single Source of Truth**: Every fact, task, or preference lives in one canonical file—never duplicated across three configs.
- **Zero-Token Sleep**: If nothing changed on disk, in the network, or on the clock, the LLM should never be invoked.
- **Progressive Adoption**: Every layer stands on its own. Start with a plain text brain and add autonomy only when you feel the pull.

---

## Repository Structure

```text
.
├── README.md                              # English overview
├── README.zh-CN.md                        # Simplified Chinese overview
├── INSTALL_PROMPT.md                      # Interactive setup guide for your Coding CLI
├── LICENSE                                # MIT License
├── spec/
│   ├── 01-brain-and-memory.md             # Layer 1: Constitution, skills, diary, Dreaming
│   ├── 02-active-pulse.md                 # Layer 2: pulse.md & single-hop next clock
│   ├── 03-passive-triggers-and-im.md      # Layer 3: edge-watch, once triggers, thin IM
│   ├── 04-local-dashboard.md              # Layer 4: Local file-driven GUI boundary
│   └── 05-subagents-and-guardrails.md     # Layer 5: Subagent dispatch, T1-T5, guardrails
├── templates/
│   ├── AGENTS.md                          # Starter agent constitution
│   ├── pulse.md                           # Starter 4-quadrant task ledger
│   ├── SKILL.md                           # Starter on-demand skill template
│   └── dreaming.md                        # Starter nightly consolidation checklist
└── examples/
    ├── edge-watch.py                      # Pure Python 3 stdlib zero-token edge watcher
    └── im-contract.md                     # Inbound event schema & IM tool contract
```

---

## Non-Goals & Zero-Maintenance Policy

This repository shares a **battle-tested architectural paradigm and protocol specification**, not a hosted runtime or cross-platform software product.

- **No managed runtime**: We do not ship installers, binaries, Docker images, or vendor-specific chat connectors.
- **No cross-platform compatibility guarantees**: Your OS and CLI evolve rapidly; your own AI is the best maintainer for your personal setup.
- **Fork freely**: Treat this repository as a blueprint to fork, strip down, and reshape around your own life and tools.

## License

Released under the [MIT License](LICENSE).
