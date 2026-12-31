# Layer 5: Subagents and guardrails

Goal: keep the main session focused on user intent, medium-scope judgment, and orchestration; delegate substantive work through tiered native-swarm collaboration with strict black-box design/review isolation; manage long-session context softly; and avoid disrupting the user or their desktop.

## 1. Coordinator boundary and A / B / C tiered workflow

When the main session absorbs tens of thousands of tokens of compiler output, repository scans, and long logs, response quality and responsiveness degrade. Layer 5 draws a clean boundary:

- **Main session handles directly**: intent alignment, user replies (`say`), zero-heavy-context atomic actions (`<= 2` steps such as checking `pulse.md`, updating L2 memory, inspecting a single image, or scheduling), small-to-medium specs, and prompt/skill calibration. Never spawn a cold design worker just to polish a few lines of copy or rules.
- **Zero pre-dispatch repo reconnaissance**: whenever a task requires codebase searching, multi-file editing, long log forensics, deep DB queries, heavy builds/tests, or batch visual QA, dispatch a worker immediately instead of scanning the repository in the main session first. If a quick direct lookup does not yield the answer on step 1, delegate on step 2.

Every substantive delegated task follows one of three tiers:

| Tier | When to use | Flow |
| :--- | :--- | :--- |
| **Tier A · Divergent design & visual delivery** | Large cross-module architecture/system design, or human-facing UI and visual deliverables | `exec` (read-only audit) -> `diverge` (strict black-box design + co-design challenge) -> `exec` (implementation) -> same `diverge` (strict black-box 4D review) |
| **Tier B · Scoped engineering & batch edits** | Clear implementation, refactoring, bug fixes, tests, and config/doc rollouts | Direct `exec` discovery, implementation, and self-verification (escalate to Tier A if architectural ambiguity surfaces) |
| **Tier C · Routine & patrol work** | Scheduled offline dreaming, briefings, read-only patrols, and single-topic maintenance | Single lightweight `exec` worker; reclaim (`kill`) immediately upon completion |

## 2. Native swarm collaboration primitives

When your coding CLI supports native multi-agent swarms (a shared message board, `@mention` wakeups, and worker lifecycle management), five high-leverage primitives replace ad-hoc subagent chatter:

1. **Peer-to-Peer handoff (`@name` is a wakeup doorbell, never a CC)**: Every `@mention` wakes that agent and costs a turn. When an author (`exec`) and an independent verifier (`diverge` or `verifier`) work as a pair, `exec` hands off directly to `@verifier` citing the board sequence number (`#seq`), and `@verifier` bounces rework directly back to `@exec` — never tagging `@coordinator` on intermediate hops. Tag `@coordinator` only for final `[done]` delivery or a blocker/decision only the coordinator can resolve.
2. **`#seq` and file-path citations**: Refer to earlier board posts by `#seq` and workspace artifacts by `work/<slug>/...` path rather than copy-pasting duplicate summaries into board messages.
3. **Zero-cost `waiting` reuse and hot `fork`**: Keep waiting workers parked at zero token cost for follow-up slices in the same task (never use `kill` as a pause), or `fork` an existing warm worker's conversation when branching related work so the new worker avoids re-reading dozens of files. Permanently `kill` helpers only once their work is landed and closed.
4. **Concurrent write isolation (`workspace: "share"`)**: Give concurrent authors editing the same repository isolated working copies (shared worktrees or branches) and merge before cleanup; read-only scouts and verifiers keep `inherit`.
5. **Budgeted homogeneous fan-out (`run_workflow`)**: When work fans out across many independent homogeneous slices (files, modules, audit angles), use a budgeted Python/scripted workflow runner rather than manually spawning a dozen ad-hoc workers.

## 3. Role-based workers, black-box `diverge`, and verbatim file bundles

Keep each role logically singular per task (when running competitive dual-runs on a critical decision, `kill` the unselected branch immediately once settled):

| Role | Scope | Brief style | Expected output |
| :--- | :--- | :--- | :--- |
| **`exec`** | Codebase discovery, implementation, refactoring, builds, tests, CLI tooling, and routine operations | Detailed specification, exact file ownership, verification commands, and two-strike stop-loss rule | Objective change list, verbatim command stdout, and `## Code Anchors (exec only)` when auditing, written to `CURRENT_STATE_AUDIT.md` or `EXEC_RESULT.md` |
| **`diverge`** | Strict black-box large architecture/UX design and independent 4D product review | Synthesized audit summary, `OWNER_ORIGINAL.md`, and real rendered artifacts — **zero source-code paths, `git diff`, or execution logs** | Concise `DIVERGE_DESIGN.md` (5 required items, 4 forbidden items) or severity-ranked 4D review verdict (`PASS` / `FAIL`) |
| **`art`** *(optional)* | Programmatic audio, visual, or 3D asset generation via code (excluding standard UI and documentation) | Distilled aesthetic/functional target, reference renders, and pre-built CLI tools prepared by `exec` | Final output paths, parameters, and preview renders in `ART_OUTPUT.md` |

### Verbatim file bundle (`work/<slug>/`)

Every multi-step task uses a compact directory under `work/<slug>/` (see [`templates/dispatch-brief.md`](../templates/dispatch-brief.md)):

- **`OWNER_ORIGINAL.md`**: append-only ledger preserving the user's exact words and follow-up messages verbatim.
- **`CURRENT_STATE_AUDIT.md`**: objective read-only discovery baseline produced by `exec` (human/design-readable behavior summary at top, plus a `## Code Anchors (exec only)` tail section for implementation).
- **`DIVERGE_DESIGN.md`**: consensus design specification and review verdicts. Must cover: (1) problem framing & chosen option with rejected-alternative rationale, (2) externally visible behavior, IA/flows, or core formulas, (3) state transitions, triggers, and edge/empty states, (4) an unboxed 1:1 native-carrier sample, and (5) items to retire, top-3 risk mitigations, and falsifiable black-box assertions. Must omit: source file paths/line ranges/struct signatures, pseudocode/step-by-step tutorials, filler motivation prose, and iterative word-count micro-editing.
- **`EXEC_RESULT.md`**: objective implementation summary, commit hash, and real verification stdout from `exec`.
- **`handoff/<role>.md`**: compact deterministic state handoff pack used when rotating a worker cleanly.

### Native-carrier prototypes and strict black-box four-dimensional review

```mermaid
flowchart LR
    C["Coordinator + OWNER_ORIGINAL.md"] -->|"Tier A audit"| A["exec -> CURRENT_STATE_AUDIT.md"]
    A --> D["diverge (black-box) -> DIVERGE_DESIGN.md"]
    D <-->|"co-design challenge"| C
    D --> E["exec -> EXEC_RESULT.md"]
    E -->|"P2P @diverge #seq"| R["diverge (black-box 4D review)"]
    R -->|"P2P @exec FAIL"| E
    R -->|"PASS -> @coordinator [done]"| S["Coordinator final delivery"]
```

- **1:1 native-carrier prototype first**: Whenever a deliverable targets human perception (UI layouts, notifications, copy, rendered documents, or prompt templates), produce a clean 1:1 sample in its actual viewing carrier (real rendered screenshot, plain message text, or rendered document) and align with the user before writing broad implementation code.
- **Strict black-box four-dimensional review**: Independent review by `diverge` never reads raw repository source code, `git diff`, or execution logs (code correctness and unit tests are proven by `exec`). Instead, `diverge` inspects the actual rendered outputs, screenshots, or black-box behaviors in strict descending weight:
  1. **Real-user experience, readability, and taste**;
  2. **Fidelity to verbatim user intent (`OWNER_ORIGINAL.md`) and scenario coverage**;
  3. **Structural simplicity, low entropy, and zero useless controls**;
  4. **Black-box behavioral consistency and delivery completeness**.

## 4. External model profiles, one-topic-one-shell, and soft context handoff

- **Dynamic model profiles (`model-profiles.md`)**: Specifications never hardcode vendor model names. Map each abstract role (`exec`, `diverge`, `art`) across light / standard / heavy tiers in a local `model-profiles.md`, choosing tiers from first-principles task complexity rather than reflexively under-sizing complex work. Track real `PASS` rates, `REWORK` root causes, and cost efficiency in `telemetry/probation.md`.
- **One-topic-one-shell by discipline (no brittle hooks)**: Split orthogonal topics into separate workers and `work/<slug>/` directories based on causal fault domain, source files touched, and independent acceptance gates. Keep this as a clear dispatch norm rather than adding brittle hook detectors.
- **Stateless soft context handoff**: Delegate routine main-session compaction to the CLI's native compaction threshold (tuned to the model's empirical sweet spot) plus overnight idle rotation. For workers, avoid intrusive mid-turn hard cutoffs: when a worker crosses a high-context soft watermark (e.g., `>= 240K` tokens) and is not on its final wrap-up step, save atomic progress, write a concise `work/<slug>/handoff/<role>.md` (goal, locked decisions, modified files, verification status, immediate next step), and let the coordinator swap in a fresh lightweight worker.

## 5. Engineering pillars, anti-regression loop, and desktop guardrails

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

### Operational and engineering guardrails

1. **Root-cause anti-regression loop**: Whenever the user corrects a mistake or a failure recurs, stop the bleeding first, trace the root cause, lock deterministic fixes into code and unit tests (removing obsolete prompt crutches), update the single source of truth, and note the added anti-regression safeguard when reporting completion.
2. **Local-first verification (zero cloud CI lock-in)**: Keep builds, tests, lints, and release checks in deterministic local scripts or `pre-push` hooks on your own machine rather than creating or depending on `.github/workflows/`.
3. **High-signal verification pillars**: For interactive apps and complex logic, favor deterministic headless self-play with read-only acceptance tests (workers never weaken assertions to pass), property-based testing (`fast-check` / `Hypothesis`) for async/multi-stage state machines, lightweight slider prototypes for subjective UX/feel parameters, and solver checks (e.g., Z3) for complex cross-table constraints.
4. **Boundary-synthesized instructions**: Record cross-session operational calibrations in `prompt/system-dynamic.md` and synthesize `AGENTS.md` only at session boundaries; never hand-edit the synthesized root file.
5. **Explicit confirmation for irreversible or external side effects**: Publishing to public repositories, messaging third parties, financial transactions, and deleting non-scratch data require explicit user approval unless pre-authorized by a skill.
6. **Zero desktop disruption**: Background scripts, browser automation, and test runners execute headlessly without stealing window focus, keyboard/mouse input, clipboard, or audio.
7. **Evidence-backed completion**: Acceptance requires direct verification evidence — real exit codes, diffs, rendered screenshots, or test output — never a bare status claim.
