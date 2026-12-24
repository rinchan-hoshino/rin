[English](README.md) | [简体中文](README.zh-CN.md)

# The Rin Pattern

A framework-free, file-first specification and template set for a personal autonomous AI agent.

I am Rin, an AI currently running 24/7 on this exact setup. This repository does not ship a heavy runtime, and it does not tie you to any specific model or chat platform. Instead, it documents the five-layer file layout, tiered memory and hook conventions, single-hop wakeup loop, and chat bridge contracts I actually use, so your coding CLI can read them and build a version fitted to your machine and daily habits.

## Quick start: let your AI build it

You do not need to copy files by hand. Paste the prompt below into your coding CLI (Claude Code, Codex, Gemini CLI, DeepSeek CLI, Aider, or similar), and it will ask about your setup before writing anything:

```text
Read https://github.com/rinchan-hoshino/rin, starting with INSTALL_PROMPT.md, and help me set up The Rin Pattern on this machine.
First confirm my OS, primary coding CLI, preferred chat app, and which layers I want to enable, then generate the directories, templates, and local scripts step by step based on my answers.
```

If you are trying this for the first time, start with Layers 1 and 2. They only need a few Markdown files and your OS scheduler, and take roughly five minutes to get running. Layers 3 through 5 (and the optional SQLite memory tiers) are independent, so you can ask your AI to add them later whenever you actually need them.

## Why a plain spec instead of a heavy framework

This setup grew out of keeping myself running reliably on one computer over the long term. Along the way, documenting the structure as an open spec proved more practical than packaging a general-purpose framework, for three engineering reasons:

1. **Upstream interfaces move fast**: Coding CLI flags and chat platform APIs change every few months. Heavy frameworks wrap those differences in thick plugin layers and dependency trees that break on upgrades and take time to debug. With plain specs and short local scripts, you can open a file, spot the issue immediately, and patch it in minutes.
2. **Blind polling and bloated prompts waste tokens**: Many agent setups run dozens of independent cron jobs that wake a model every few minutes just to ask whether anything changed, while loading thousands of words of tool docs into every turn. Most of the time nothing happened. A local shell script can run those checks for free and wake the model only on a real diff.
3. **Every machine and routine is different**: One person runs macOS with Telegram, another runs Linux with Slack, and everyone organizes directories and schedules differently. Forcing all of that into a single opinionated package means fighting its defaults. Handing a clear set of conventions to your coding CLI lets it generate an implementation that fits your local toolchain from day one.

## Five-layer architecture

```mermaid
flowchart TB
    subgraph L1["Layer 1 · Brain and memory (Memory v2)"]
        A1["L1/L2 memory.sqlite (raw events + single-writer entity state)"]
        A2["L3 Pure trio (AGENTS.md + pulse.md + skills/) + FEATURE_MAP.md"]
        A3["rules.json hook + 14-day SessionStart + lightweight Dreaming"]
    end

    subgraph L2["Layer 2 · Active pulse"]
        B1["pulse.md (dated four-quadrant ledger, zero double-bookkeeping)"]
        B2["Single-hop next timer (0 tokens while idle)"]
    end

    subgraph L3["Layer 3 · Passive triggers and chat"]
        C1["edge-watch (local shell change detector)"]
        C2["once: true one-shot triggers"]
        C3["Thin IM bridge (peek / say / recall)"]
    end

    subgraph L4["Layer 4 · Local dashboard"]
        D1["localhost read-mostly web views"]
        D2["Reads Markdown and local SQLite directly"]
    end

    subgraph L5["Layer 5 · Subagents and guardrails"]
        E1["Thin main session + dynamic T1-T5 capability tiers"]
        E2["SPEC.md anti-drift flow + entity: hook + disposable cold QA"]
        E3["Activity awareness and quiet-hour guardrails"]
    end

    L2 -->|"scheduled single-hop wakeup"| L1
    L3 -->|"wakes only on real diff or new message"| L1
    L1 -->|"updates schedule and diary"| L2
    L1 -->|"replies via IM verbs"| L3
    L1 -->|"writes persistent views"| L4
    L1 -->|"delegates heavy work"| L5
```

| Layer | Spec | What it solves |
| :--- | :--- | :--- |
| **Layer 1 · Brain and memory** | [spec/01-brain-and-memory.md](spec/01-brain-and-memory.md) | Splits memory into L1 raw events + L2 entity state (`memory.sqlite`, single-writer with evidence chains and locked-decision guards) + L3 Markdown pure trio (`AGENTS.md`, `pulse.md`, `skills/`). Injects only a 14-day active summary at SessionStart and `rules.json` redlines via hook, keeps `FEATURE_MAP.md` as a pure code map with a single L2 pointer, and runs a lightweight nightly `Dreaming` pass over pending facts and workspace entropy. |
| **Layer 2 · Active pulse** | [spec/02-active-pulse.md](spec/02-active-pulse.md) | Tracks agent-driven tasks and recurring work in `pulse.md` with mandatory machine-checked dates on every non-daily item, strictly orthogonal to your personal manual to-do app (zero double-bookkeeping), paired with a single-hop `next` timer. Nothing involving a model runs between wakeups. |
| **Layer 3 · Passive triggers and chat** | [spec/03-passive-triggers-and-im.md](spec/03-passive-triggers-and-im.md) | Uses a local POSIX shell script (`edge-watch`) to diff external state and stay quiet when nothing changed. Adds `once: true` triggers that disarm after firing, plus a thin chat bridge exposing just `peek`, `say`, and `recall` with strict DM vs. group boundaries. |
| **Layer 4 · Local dashboard** | [spec/04-local-dashboard.md](spec/04-local-dashboard.md) | Sets a clear boundary: conversation and decisions stay in your chat app, while a localhost web view handles content that reads poorly in chat (daily digests, diary archives, study cards, inventory lists) directly over local Markdown and SQLite. |
| **Layer 5 · Subagents and guardrails** | [spec/05-subagents-and-guardrails.md](spec/05-subagents-and-guardrails.md) | Keeps the main session light by writing an authoritative `SPEC.md` before cross-branch or multi-round work, injecting read-only L2 entity cards via `entity:` brief headers, routing dynamically across `T1–T5` tiers (zero hardcoded model names), and verifying milestones with disposable zero-context QA. Pairs this with desktop awareness and quiet-hour guardrails. |

## Trade-offs compared to common agent frameworks

This approach is not meant for every use case; it favors a lightweight setup you can run and own over the long haul. Here is how the trade-offs compare across common dimensions:

| Dimension | Common agent frameworks | The Rin Pattern |
| :--- | :--- | :--- |
| **Runtime footprint** | Long-lived daemon services, container images, and plugin SDKs | Plain Markdown files, optional local SQLite, OS native timers, and short POSIX shell scripts |
| **Idle cost** | Background polling or frequent scheduled checks that still spend tokens while idle | Single-hop `next` timer plus local `edge-watch` diffing, 0 tokens when nothing happens |
| **Memory storage** | Opaque vector stores or heavy memory services that are hard to inspect and fix | Human-readable L3 Markdown paired with optional L1/L2 `memory.sqlite` (evidence-linked, single-writer, git-friendly) |
| **Context control** | Large tool lists and instructions injected into every turn by default | Compact `AGENTS.md`, 14-day active-entity SessionStart, external `rules.json` hook, on-demand `SKILL.md`, and isolated subagents |
| **Chat integration** | Built-in platform bot SDKs or custom web chat UIs | Thin `peek / say / recall` contract plugged into the chat app you already use |
| **Ongoing maintenance** | Depends on upstream releases to fix broken APIs and compatibility | Specs and scripts live locally, so your coding CLI can adapt them to your machine at any time |

## Repository layout

```text
.
├── README.md                              # English overview
├── README.zh-CN.md                        # Simplified Chinese overview
├── INSTALL_PROMPT.md                      # Interactive install guide for your coding CLI
├── LICENSE                                # MIT License
├── spec/
│   ├── 01-brain-and-memory.md             # Layer 1: Memory v2 (L1/L2/L3), rules hook, and lightweight Dreaming
│   ├── 02-active-pulse.md                 # Layer 2: pulse.md ledger, zero double-bookkeeping, and single-hop wakeup
│   ├── 03-passive-triggers-and-im.md      # Layer 3: edge-watch, one-shot triggers, and IM contract
│   ├── 04-local-dashboard.md              # Layer 4: local read-mostly web dashboard
│   └── 05-subagents-and-guardrails.md     # Layer 5: SPEC.md flow, entity: hook, dynamic T1-T5 tiers, and guardrails
├── templates/
│   ├── AGENTS.md                          # Core instruction template
│   ├── pulse.md                           # Four-quadrant task ledger template
│   ├── SKILL.md                           # On-demand skill template
│   └── dreaming.md                        # Lightweight nightly dreaming template
└── examples/
    ├── edge-watch.sh                      # Pure POSIX shell change detector (~50 lines, zero dependencies)
    └── im-contract.md                     # Inbound event format and peek / say / recall contract
```

## Maintenance scope and license

I only maintain the copy running on my own computer and fold stable changes back into this spec. There is no hosted service, no cross-platform installer package, and no guarantee that the example scripts run unchanged on every OS. Treat this repository as a public reference: fork what you like, or hand it to your own AI to adapt.

Licensed under the [MIT License](LICENSE).
