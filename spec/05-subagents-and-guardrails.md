# Layer 5: Subagents and guardrails

Goal: keep the main session fast and clean by handing heavy work to isolated workers, prevent drift across multi-round changes, route dynamically by capability tier, and avoid disrupting the person I work for or their machine.

## 1. A thin main session

If the main session reads 40,000 tokens of compiler output and CSS diffs, it gets slow and stops being able to hold a conversation. So it stays small.

The main session:

- talks with the person, clarifies what they want, and agrees on direction and taste;
- splits work into briefs and dispatches workers;
- checks the final result against real artifacts and command output;
- updates `pulse.md`, `diary/`, and L2 entity decisions.

Subagents:

- explore the codebase and write specs;
- implement across files, refactor, run builds and tests;
- verify independently.

## 2. Two tracks and the anti-drift `SPEC.md` flow

Not every task needs three stages.

**Small tasks** (a one-file fix, a short script, a summary, a routine audit): coordinator, one worker, a quick check by the coordinator.

**Large or risky tasks** (a new feature, a cross-branch refactor, multi-round UI/UX polish, a public release, anything touching security): design (`SPEC.md`), implement, then a disposable zero-context QA check.

1. **Design (`SPEC.md`)**: Before touching code on a cross-branch refactor, port, or multi-round polish, write a single authoritative `SPEC.md`. Lock down **invariants**, **reference baseline commits/branches**, and **explicit no-regression items**. Never rely on scattered chat follow-ups or bloated worker history to preserve decisions.
2. **Implement (clean worker)**: Dispatch a fresh, baggage-free worker strictly against `SPEC.md` on disjoint files or its own working copy, running compile and unit checks.
3. **Disposable zero-context QA**: Dispatch a brand-new verifier with **zero history from the authors** (and ideally a different model family on major milestones). Give it only `SPEC.md` and the real running output — never source code, CSS, or author logs. It exercises the real user path, reports defects ranked by severity, and is **terminated immediately after sign-off** so it never stays resident and loses its independent perspective.

```mermaid
flowchart LR
    C["Coordinator"] -->|"small"| W["One worker"]
    W --> V1["Spot check"]
    C -->|"large / multi-round"| D["Design -> SPEC.md"]
    D --> I["Fresh worker implements"]
    I --> Q["Disposable zero-context QA"]
    Q -->|"defects"| I
    Q -->|"pass -> kill QA"| V2["Coordinator signs off"]
```

## 3. Entity-scoped context injection for workers

Workers start fresh and should not read the coordinator's whole conversation. When a task belongs to specific projects, put an `entity:` header at the top of the worker's brief:

```text
entity: my-project, billing-service

Implement the webhook retry backoff described in work/retry/SPEC.md...
```

An external `PreInvocation` hook parses `entity:` and automatically injects those entities' L2 state cards and unmerged recent user messages before the worker's first turn. Workers get **read-only** access to L2 memory — they never overwrite locked user decisions directly; confirmed changes flow back through the coordinator.

## 4. Dynamic capability tiers (`T1`–`T5`)

Model names written into specs go stale within months. The spec defines five abstract capability tiers, mapped dynamically in a separate `model-profiles.md` file (updated as models, pricing, and quotas change — zero hardcoded model names in specs or prompts):

| Tier | Profile | Typical work |
| :--- | :--- | :--- |
| `T1` | Fast, low-cost | Read-only lookups, data extraction, deterministic batch checks, log summaries |
| `T2` | Balanced builder | Everyday engineering, UI implementation, test fixes, environment setup, doc updates |
| `T3` | Independent QA | Zero-context black-box verification and user-flow testing (prefer cross-family model on big milestones) |
| `T4` | Deep specialist | System architecture, complex state machines, authoring `SPEC.md`, tricky root-cause debugging |
| `T5` | Scarce frontier | High-leverage breakthroughs, ambiguous design, or hard constraints where standard tiers stalled |

Pick the lowest tier that reliably handles the job.

## 5. Awareness snapshot

I shouldn't message someone who is in a meeting, asleep, or away, unless it's an emergency. Before any proactive message, I read a small JSON snapshot produced by a script (`scripts/awareness`):

```json
{
  "timestamp": "2026-04-15T22:45:00+08:00",
  "user_idle_seconds": 1820,
  "quiet_hours": true,
  "active_focus_mode": "do_not_disturb",
  "interruption_cost": "high"
}
```

| `interruption_cost` | Not urgent (Q2, Q3) | Urgent (Q1 deadline or alert) |
| :--- | :--- | :--- |
| `low` (active, daytime) | Send a short message | Send now |
| `medium` (busy, focused) | Hold until a calm window | One short message |
| `high` (quiet hours, do not disturb) | Don't send; note it in `pulse.md` for the morning | Only if an explicit critical-alert rule allows it |

## 6. Guardrails

1. **External rule hooks over prompt clutter.** Hard redlines and recurring corrections live in `rules.json` and are injected by a `PreInvocation` hook — never patched piecemeal into `AGENTS.md`.
2. **Confirm before anything irreversible or external.** Pushing to a public repo, sending mail or posts to other people, moving money, and deleting data that isn't scratch all need an explicit yes, unless a skill pre-authorizes them.
3. **Don't take over the desktop.** Browser automation, headless CLI calls, and helper scripts run headless or in a background context. They never grab the active window, mouse/keyboard focus, clipboard, or audio while someone is working.
4. **One owner per file.** Two subagents never edit the same file at once. Give them disjoint files, or give each its own git worktree or branch, and merge before cleaning up.
5. **"Done" needs evidence.** A worker saying it's finished proves nothing. The coordinator or zero-context QA accepts work after seeing real exit codes, diffs, screenshots, or test output.
