# Layer 5: Subagents and guardrails

Goal: keep the main session focused on user intent and orchestration, delegate substantive work to role-separated workers with verbatim requirement fidelity, manage long-session context cleanly, and avoid disrupting the user or their desktop.

## 1. Coordinator role and co-design challenge

When the main session absorbs tens of thousands of tokens of compiler output, repository scans, and file diffs, response quality and responsiveness degrade. Layer 5 keeps the main session dedicated to four responsibilities:

- **Intent alignment**: listen to the user, clarify open-ended requirements, and align on taste and scope.
- **Orchestration**: prepare file-backed briefs and dispatch single-role workers.
- **Co-design challenge**: never rubber-stamp a worker's first draft. Inspect primary evidence, challenge weak assumptions, propose improvements, and iterate with the worker until both reach consensus before moving to the next phase.
- **User communication**: digest objective worker outputs and reply to the user in clear, direct terms.

## 2. Role-based workers and verbatim file handoff

Every substantive task is organized around three logically singular worker roles dispatched exclusively by the coordinator (workers never spawn nested subagents; cross-role requests route back through the coordinator):

| Role | Scope | Brief style | Expected output |
| :--- | :--- | :--- | :--- |
| **`exec`** | Codebase discovery, implementation, refactoring, builds, tests, CLI tooling, and routine operations | Detailed specification, exact file ownership, verification commands, and two-strike stop-loss rule | Objective change list, verbatim command stdout, and edge-case findings in `EXEC_RESULT.md` |
| **`diverge`** | Pure read-only architecture/UX design, brainstorming, and independent holistic review (same logical role handles design and review, separated from `exec`) | Concise synthesis plus paths to primary inputs only; no raw repo bulk-scanning or code editing | Concrete design specification (`DIVERGE_DESIGN.md`) or severity-ranked four-dimensional review verdict |
| **`art`** *(optional)* | Programmatic audio, visual, or 3D asset generation via code (excluding standard UI and documentation) | Distilled aesthetic/functional target, reference renders, and pre-built CLI tools prepared by `exec` | Final output paths, parameters, and preview renders in `ART_OUTPUT.md` |

For `art` tasks, keep context lean: the coordinator distills the requirement before dispatch, and `exec` builds any required CLI wrappers or environment setup beforehand so expensive creative iterations stay focused on the asset itself.

### Verbatim file bundle (`work/<slug>/`)

Instead of passing lossy verbal summaries across turns, every multi-step task uses a compact directory under `work/<slug>/` (see [`templates/dispatch-brief.md`](../templates/dispatch-brief.md)):

- **`OWNER_ORIGINAL.md`**: append-only ledger preserving the user's exact words and follow-up messages verbatim.
- **`CURRENT_STATE_AUDIT.md`**: objective read-only discovery baseline produced by `exec` when existing state must be mapped first.
- **`DIVERGE_DESIGN.md`**: consensus design specification and review records agreed between `diverge` and the coordinator.
- **`EXEC_RESULT.md`**: objective implementation summary and real verification stdout from `exec`.
- **`handoff/<role>.md`**: compact deterministic state handoff pack used when rotating a worker cleanly.

### Native-carrier prototypes and four-dimensional review

For small single-point edits, the coordinator dispatches `exec` directly and spot-checks the result. For larger features, refactors, or user-facing deliverables, follow the full pipeline:

```mermaid
flowchart LR
    C["Coordinator + OWNER_ORIGINAL.md"] -->|"discovery (if needed)"| A["exec -> CURRENT_STATE_AUDIT.md"]
    A --> D["diverge -> DIVERGE_DESIGN.md"]
    D <-->|"co-design challenge"| C
    D --> E["exec -> EXEC_RESULT.md"]
    E --> R["diverge -> 4D holistic review"]
    R -->|"REWORK"| E
    R -->|"PASS"| S["Coordinator final delivery"]
```

- **1:1 native-carrier prototype first**: Whenever a deliverable targets human perception (UI layouts, notifications, copy, rendered documents, or prompt templates), produce a clean 1:1 sample in its actual viewing carrier (real rendered screenshot, plain message text, or rendered document) and align with the user before writing broad implementation code.
- **Four-dimensional review priority**: Independent review by `diverge` evaluates deliverables in strict descending priority rather than collapsing into a unit-test-only check:
  1. **Real-user experience, readability, and taste** (inspect the actual rendered artifact directly);
  2. **Structural simplicity and low entropy** (minimal moving parts, zero redundancy);
  3. **Fidelity to verbatim user intent** (`OWNER_ORIGINAL.md`);
  4. **Functional correctness, edge cases, and mechanical verification gates**.

## 3. External model profiles and empirical outcome tracking

Specifications and prompts never hardcode specific model names. A local `model-profiles.md` file maps each abstract role (`exec`, `diverge`, `art`) to whatever models are currently available in the user's environment.

Model selection is governed by empirical results rather than static benchmarks or automatic pass counters: record real first-pass user acceptance (`PASS`), rework events (`REWORK` with root cause), and resource usage in a local ledger (`telemetry/probation.md`), and promote or rotate default role assignments from real task outcomes.

## 4. Context sweet-spot watermark and lightweight state handoff

Long-running sessions degrade in attention quality, latency, and cost well before reaching a model's nominal maximum context window:

- **Model-tuned sweet-spot watermarks**: Configure automatic compaction and idle session-rotation watermarks around the empirical cost/quality sweet spot of whichever model powers the session, rather than letting context grow unbounded.
- **Deterministic state handoff (`work/<slug>/handoff/<role>.md`)**: When a session or worker crosses a major phase boundary (discovery to implementation, design to review), approaches its rotation watermark, or sits idle past the model's prompt-cache keepalive window, export a compact structured handoff file capturing the goal, locked decisions, modified files, verification status, and immediate next step. Retire the stale worker instance and spawn a clean replacement reading the handoff file so continuity is preserved without paying cold-context overhead.

## 5. Awareness snapshot and desktop guardrails

Before sending proactive notifications or running local checks, read a lightweight JSON snapshot produced by `scripts/awareness`:

```json
{
  "timestamp": "2026-04-15T22:45:00+08:00",
  "user_idle_seconds": 1820,
  "quiet_hours": true,
  "active_focus_mode": "do_not_disturb",
  "interruption_cost": "high"
}
```

| `interruption_cost` | Routine or non-urgent | Urgent alert or hard deadline |
| :--- | :--- | :--- |
| `low` (active, daytime) | Send concise message | Send immediately |
| `medium` (busy, focused) | Hold until a calm window | Single concise message |
| `high` (quiet hours, do not disturb) | Defer and record in `pulse.md` | Send only if explicitly permitted by critical-alert rules |

### Operational guardrails

1. **Boundary-synthesized instructions**: Record cross-session operational calibrations in `prompt/system-dynamic.md` and synthesize `AGENTS.md` only at session boundaries; never hand-edit the synthesized root file.
2. **Explicit confirmation for irreversible or external side effects**: Publishing to public repositories, messaging third parties, financial transactions, and deleting non-scratch data require explicit user approval unless pre-authorized by a skill.
3. **Zero desktop disruption**: Background scripts, browser automation, and test runners execute headlessly without stealing window focus, keyboard/mouse input, clipboard, or audio.
4. **Disjoint file ownership**: Two active workers never edit the same file concurrently; assign disjoint files or isolated git worktrees/branches and integrate before cleanup.
5. **Evidence-backed completion**: Acceptance requires direct verification evidence — real exit codes, diffs, rendered screenshots, or test output — never a bare status claim.
