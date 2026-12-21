# Layer 1 · Brain & Memory

> **Goal**: Give an autonomous agent durable identity, domain knowledge, and long-term memory using plain, version-controllable Markdown files—without blowing up the context window or relying on opaque vector databases.

---

## 1. Core Architecture

Layer 1 separates memory into **four distinct strata** based on volatility and read frequency:

| Stratum | Path | Loaded When | Mutability |
| :--- | :--- | :--- | :--- |
| **Constitution** | `AGENTS.md` | Every session (always in system prompt) | Rarely edited; high bar for changes |
| **Skill Index + Skills** | `skills/<name>/SKILL.md` | Index only at boot; full file read **on demand** | Updated when workflows evolve |
| **Daily Diary** | `diary/YYYY-MM-DD.md` | Written continuously; read for recent context | Append-only during the day |
| **Offline Consolidation** | `Dreaming` routine | Once nightly (low-cost offline pass) | Distills diary -> skills/rules; prunes clutter |

```mermaid
flowchart LR
    A["Always-On Prompt<br/>(AGENTS.md + Skill Index)"] --> B["Active Session"]
    B -->|"Reads only when triggered"| C["skills/*/SKILL.md"]
    B -->|"Appends facts & decisions"| D["diary/YYYY-MM-DD.md"]
    D -->|"Nightly Dreaming pass"| E["Distill & Prune"]
    E -->|"Updates stable rules"| C
    E -->|"Rare structural upgrades"| A
```

---

## 2. `AGENTS.md` — The Core Constitution

`AGENTS.md` is the **only** large instruction file guaranteed to sit in every session's prompt. Because it is paid for on every single turn, it must stay short, dense, and evergreen (target: **< 150 lines**).

### What Belongs in `AGENTS.md`
1. **Operating Principles**: Anti-entropy, KISS, first principles, evidence over hallucination, parallel tool batching.
2. **Hard Boundaries**: Security rules, privacy boundaries (DM vs. group), confirmation gates for destructive or external actions.
3. **Delegation & Scheduling Rules**: Pointers to Layer 2 (`pulse.md`) and Layer 5 (subagent dispatch).
4. **Optional Persona & Communication Style**: Tone, conciseness, and how to interact with the user. (Subagents explicitly ignore persona rules so they stay purely task-focused.)

### What Never Belongs in `AGENTS.md`
- Detailed API recipes, shell one-liners, or domain checklists (move to `skills/*/SKILL.md`).
- Temporary reminders or dated tasks (move to `pulse.md`).
- Historical logs or past bugs (move to `diary/`).

---

## 3. On-Demand Skills (`skills/*/SKILL.md`)

Loading every domain manual into the system prompt wastes thousands of tokens per turn and degrades instruction adherence. Layer 1 uses **progressive disclosure**:

1. **Compact Index**: Each skill begins with minimal YAML frontmatter (`name` and a single-sentence `description` defining its exact trigger condition).
2. **Boot-Time Cost**: Only the `(name, path, description)` table is exposed in the system prompt (~15–25 tokens per skill).
3. **Just-In-Time Read**: When a user request or scheduled event matches a skill's trigger, the agent reads that specific `SKILL.md` in full before acting.

### Skill File Contract

```yaml
---
name: finance-review
description: Use when reviewing monthly budgets, checking recurring subscriptions, or auditing expense logs.
---
# Finance Review

## Source of Truth
- Ledger path: `data/expenses.csv`

## Procedure
1. ...

## Known Pitfalls
- ...
```

### Anti-Bloat Rules
- One skill = one cohesive domain (avoid 50 micro-skills or 1 giant 2,000-line manual).
- Keep each `SKILL.md` under ~300 lines; split reference tables into sibling files (`skills/<name>/reference.md`) loaded only when needed.

---

## 4. Daily Append-Only Diary (`diary/YYYY-MM-DD.md`)

Short-term episodic memory lives in dated Markdown files under `diary/`.

### Format Contract
Each entry is a timestamped, scannable bullet block recording **facts, decisions, and open loops**—never raw tool dumps or verbose transcripts:

```markdown
# 2026-04-12

## 09:15 · Morning Check
- Synced calendar: 2 meetings today (14:00 design review, 16:30 dentist).
- Flagged expiring SSL certificate on staging server; added Q1 item to `pulse.md`.

## 18:40 · Backup Audit
- Verified weekly off-site backup completed cleanly (42.3 GB, 0 errors).
- Decision: keep 14-day retention window instead of 30-day to stay under storage tier.
```

### Why Plain Markdown Beats Vector DBs for Personal Agents
- **Zero drift**: You can `grep` or `ripgrep` exact dates, amounts, and decisions with 100% precision.
- **Inspectable & editable**: The user can open any file in a text editor and fix a wrong fact in 5 seconds.
- **Git-friendly**: Full history and diffability for free.

---

## 5. Nightly Offline `Dreaming` Routine

Without periodic maintenance, file-based memory accumulates entropy: stale notes, repeated mistakes, and scattered temporary files. **Dreaming** is a scheduled offline pass (typically late at night during quiet hours) that consolidates memory while the user sleeps.

### Dreaming Pipeline

```text
INPUT:  Today's diary + recent error logs + workspace directory tree
STEPS:
  1. Distill Facts:      Promote durable preferences or stable facts into the right `skills/*/SKILL.md`.
  2. Error-to-Rule:      If the agent made a repeatable mistake today, write a concise prevention rule
                         into the relevant skill (root cause fix, not a one-off patch).
  3. Cross-Check Pulse:  Ensure every open loop in today's diary is tracked in `pulse.md` (or closed).
  4. Entropy Sweep:      Delete expired scratch files, merge duplicate notes, fix broken links,
                         and flag any `SKILL.md` growing past its line budget.
  5. Summarize:          Append a 3–5 line `## Dreaming Summary` to today's diary.
OUTPUT: Cleaner workspace, sharper skills, zero user notifications (silent unless critical).
```

### Invariants
- **Idempotent**: Running Dreaming twice on the same day produces no duplicate entries.
- **Non-disruptive**: Never sends chat notifications during quiet hours; any non-urgent finding is placed in `pulse.md` for the morning.
- **Conservative on `AGENTS.md`**: Dreaming may propose edits to `AGENTS.md`, or apply only minor typo/hygiene fixes; structural constitution changes should be reviewed by the user.
