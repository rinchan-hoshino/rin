# Subagent dispatch layout and brief templates

Every substantive task gets a lightweight file bundle under `work/<slug>/` (one topic per shell, no separate database or task registry):

```text
work/<slug>/
├── OWNER_ORIGINAL.md       # Verbatim user request and every follow-up message (append-only)
├── CURRENT_STATE_AUDIT.md  # Objective read-only discovery report from `exec` (with `## Code Anchors (exec only)` tail)
├── DIVERGE_DESIGN.md       # Black-box design consensus agreed between `diverge` and coordinator + review logs
├── EXEC_RESULT.md          # Objective implementation report, commit hash, file list, and real verification stdout
├── ART_OUTPUT.md           # Programmatic media output paths, parameters, and preview renders (when needed)
└── handoff/
    └── <role>.md           # Compact deterministic state handoff pack for clean soft context handoff
```

Keep each role (`exec`, `diverge`, `art`) logically singular per task, cite board `#seq` numbers and file paths rather than copy-pasting duplicate summaries, and use Peer-to-Peer `@name` handoffs between author and verifier (tag `@coordinator` only on final `[done]` or coordinator-level blockers).

---

## 1. Execution brief (`exec`: Tier A audit/build, Tier B scoped engineering, Tier C routine)

```markdown
entity: <single-project-id>
Role: exec
Task: work/<slug>/

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/DIVERGE_DESIGN.md (omit if initial Tier A discovery or Tier B/C)
- work/<slug>/CURRENT_STATE_AUDIT.md (use `## Code Anchors (exec only)` for implementation)

Owned files / workspace:
- <exact files or workspace:"share" isolated working copy when editing concurrently>
- Do not touch: <disjoint files owned by other tasks>

Objective and acceptance criteria:
1. <concrete deliverable 1>
2. <concrete deliverable 2>

Constraints:
- Never edit synthesized AGENTS.md directly; no mock/silent-fallback shortcuts; clean up dead code and update FEATURE_MAP.md (keep its top L2 pointer).
- For Tier A read-only discovery, write human/design-readable facts at the top of `CURRENT_STATE_AUDIT.md` and place exact paths/symbols under `## Code Anchors (exec only)`.
- Stop-loss rule: if the same failure repeats twice, stop patching symptoms, record root-cause findings, and escalate.

Verification commands to run and report verbatim:
- <local build / test / lint / mechanical check commands>

Done looks like:
- Write objective change list, commit hash (if applicable), and verbatim command stdout to `work/<slug>/EXEC_RESULT.md`.
- Peer-to-Peer handoff: if paired with a verifier/reviewer, post directly to `@<verifier>` citing `#<seq>` (do not `@coordinator`). Otherwise post `@coordinator [done] <summary>` and park (`swarm_wait`).
```

---

## 2. Divergent brief (`diverge`: Tier A strict black-box design OR independent 4D review)

### Mode A: Strict black-box design

```markdown
entity: <single-project-id>
Role: diverge (strict black-box, read-only)
Task: work/<slug>/

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/CURRENT_STATE_AUDIT.md (stop before `## Code Anchors (exec only)`)
- <visual reference images or black-box captures, if any>

Strict black-box boundary:
- Never read project source code, `git diff`, or execution logs. If current-state facts are missing, return to `@coordinator` for `exec` discovery.
- Do not modify any file other than `work/<slug>/DIVERGE_DESIGN.md`.

Deliverable (`work/<slug>/DIVERGE_DESIGN.md`):
- Must include: (1) problem framing & chosen option with rejected alternatives; (2) externally visible behavior, IA/flows, or core formulas; (3) state transitions, triggers, and edge/empty states; (4) an unboxed 1:1 native-carrier sample; (5) items to retire, top-3 risk mitigations, and falsifiable black-box assertions.
- Must omit: source file paths/line ranges/struct signatures, pseudocode/step-by-step tutorials, filler motivation prose, and iterative word-count micro-editing.
- Post `@coordinator [done] <summary>` and park (`swarm_wait`).
```

### Mode B: Independent black-box four-dimensional review

```markdown
Role: diverge (independent black-box review, read-only)
Task: work/<slug>/

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/DIVERGE_DESIGN.md
- work/<slug>/EXEC_RESULT.md (entry points and summary only)
- <paths to real rendered outputs, screenshots, or black-box artifacts>

Strict black-box boundary:
- Never inspect repository source code, `git diff`, or raw execution logs; code correctness and unit tests are proven by `exec`.

Review priority (strict descending weight):
1. Real-user experience, readability, and taste (inspect the actual rendered artifact directly).
2. Fidelity to verbatim user intent in `OWNER_ORIGINAL.md` and scenario coverage.
3. Structural simplicity, low entropy, and zero useless controls.
4. Black-box behavioral consistency and delivery completeness.

Deliverable:
- Append verdict (`VERDICT: PASS | FAIL`) and severity-ranked observable findings (no source line numbers) to `work/<slug>/DIVERGE_DESIGN.md`.
- Peer-to-Peer handoff: on `FAIL`, bounce directly to `@<exec>` citing `#<seq>` (do not `@coordinator`); on `PASS`, post `@coordinator [done] <summary>` and park (`swarm_wait`).
```

---

## 3. Programmatic media brief (`art`, optional)

```markdown
entity: <single-project-id>
Role: art
Task: work/<slug>/

Input (minimal distilled context only):
- Target visual/audio/3D goal: <concise aesthetic and functional goal distilled by coordinator>
- Reference assets / current renders: <exact image or media paths>
- Ready-to-run CLI / pipeline wrapper prepared by `exec`: <command and usage>

Constraints:
- Do not perform open-ended desktop GUI exploration or environment setup; request any missing tooling from `exec` via `@coordinator`.

Deliverable:
- Write output paths, key parameters, and before/after renders to `work/<slug>/ART_OUTPUT.md`, post `@coordinator [done] <summary>`, and park (`swarm_wait`).
```

---

## 4. Stateless soft context handoff pack (`work/<slug>/handoff/<role>.md`)

Generate at a natural milestone when a worker crosses its soft context watermark (e.g., `>= 240K` tokens) and is not on its final wrap-up step, so a fresh lightweight worker resumes without re-reading full logs:

```markdown
# State Handoff: <slug> (<role>)

- Goal: <one-sentence objective>
- Locked decisions: <bulleted consensus points with artifact/file references>
- Active / modified files: <exact paths and current state>
- Verification status: <what passed, what remains>
- Immediate next step: <exact starting action for the fresh worker>
```
