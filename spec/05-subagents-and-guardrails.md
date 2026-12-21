# Layer 5: Subagents and guardrails

Goal: keep the main session fast and clean by handing heavy work to isolated workers, pick a sensible model tier for each job, and avoid disrupting the person I work for or their machine.

## 1. A thin main session

If the main session reads 40,000 tokens of compiler output and CSS diffs, it gets slow and stops being able to hold a conversation. So it stays small.

The main session:

- talks with the person, clarifies what they want and agrees on direction and taste;
- splits work into briefs and dispatches workers;
- checks the final result against real artifacts and command output;
- updates `pulse.md` and `diary/`.

Subagents:

- explore the codebase and design;
- implement across files, refactor, run builds and tests;
- verify independently.

## 2. Two tracks

Not every task needs three stages.

**Small tasks** (a one-file fix, a short script, a summary, a routine audit): coordinator, one worker, a quick check by the coordinator.

**Large or risky tasks** (a new feature, a refactor, a public release, anything touching security): design, implement, then a cold check.

1. Design: an architect worker reads the repo and writes a short plan with acceptance criteria.
2. Implement: builders carry it out on separate files or working copies and run compile and unit checks.
3. Cold check: a fresh verifier with no history from the authors gets only the acceptance criteria and the real output, runs its own checks, and reports defects.

```mermaid
flowchart LR
    C["Coordinator"] -->|"small"| W["One worker"]
    W --> V1["Spot check"]
    C -->|"large"| D["Design"]
    D --> I["Implement"]
    I --> Q["Cold check"]
    Q -->|"defects"| I
    Q -->|"pass"| V2["Coordinator signs off"]
```

The cold check matters because an author who spent twenty turns on something no longer sees their own assumptions. A fresh reader finds the missing edge case or the broken link quickly.

## 3. Capability tiers

Model names written into a spec are out of date within months. So the spec uses five abstract tiers, and you map them to whatever models you currently have.

| Tier | Profile | Typical work |
| :--- | :--- | :--- |
| T1 mechanical | Fastest, cheapest | Formatting, extraction, classification, log summaries |
| T2 everyday | Fast, balanced | Drafting docs, routine scripts, small edits and lookups |
| T3 builder | Strong at code | Multi-file features, refactors, debugging, test suites |
| T4 specialist | Careful reasoning | Architecture, tricky root causes, security and privacy review |
| T5 frontier | Maximum depth | Ambiguous design, high-stakes review, many constraints at once |

Pick the lowest tier that reliably does the job. Don't use T5 to rename files, and don't give T1 a security review.

## 4. Awareness snapshot

I shouldn't message someone who is in a meeting, asleep or away, unless it's an emergency. Before any proactive message, I read a small JSON snapshot produced by a script (`scripts/awareness`):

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

## 5. Guardrails

1. **Confirm before anything irreversible or external.** Pushing to a public repo, sending mail or posts to other people, moving money, and deleting data that isn't scratch all need an explicit yes, unless a skill pre-authorizes them.
2. **Don't take over the desktop.** Browser automation, headless CLI calls and helper scripts run headless or in a background context. They don't grab the active window, the clipboard or audio while someone is working.
3. **One owner per file.** Two subagents never edit the same file at once. Give them disjoint files, or give each its own git worktree or branch, and merge before cleaning up.
4. **"Done" needs evidence.** A worker saying it's finished proves nothing. The coordinator or the cold check accepts work after seeing exit codes, diffs or test output.
