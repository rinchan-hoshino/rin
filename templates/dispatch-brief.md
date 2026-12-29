# Subagent dispatch layout and brief templates

Every substantive task gets a lightweight file bundle under `work/<slug>/` (no separate database or task registry):

```text
work/<slug>/
├── OWNER_ORIGINAL.md       # Verbatim user request and every follow-up message (append-only)
├── CURRENT_STATE_AUDIT.md  # Objective read-only discovery report from `exec` (when needed)
├── DIVERGE_DESIGN.md       # Design consensus agreed between `diverge` and coordinator + review logs
├── EXEC_RESULT.md          # Objective implementation report, file list, and real verification stdout
├── ART_OUTPUT.md           # Programmatic media output paths, parameters, and preview renders (when needed)
└── handoff/
    └── <role>.md           # Compact deterministic state handoff pack for clean worker rotation
```

Keep each role (`exec`, `diverge`, `art`) logically singular per task, and pass file paths rather than lossy verbal summaries. Workers never spawn nested subagents; cross-role requests route back through the coordinator.

---

## 1. Execution brief (`exec`: discovery, implementation, testing, tooling)

```markdown
Role: exec
Task: work/<slug>/
Entity context: <project-id>

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/DIVERGE_DESIGN.md (omit if this is the initial discovery pass)

Owned files / workspace:
- <exact files or isolated worktree/branch>
- Do not touch: <disjoint files owned by other tasks>

Objective and acceptance criteria:
1. <concrete deliverable 1>
2. <concrete deliverable 2>

Verification commands to run and report verbatim:
- <build / test / lint / mechanical check commands>

Stop-loss rule:
- If the same failure repeats twice, stop patching symptoms, record root-cause findings, and report to the coordinator.

Done looks like:
- Write objective change list and real command stdout to `work/<slug>/EXEC_RESULT.md` (with a <=30-line summary at top).
```

---

## 2. Divergent brief (`diverge`: read-only design OR independent four-dimensional review)

### Mode A: Read-only design

```markdown
Role: diverge (read-only)
Task: work/<slug>/

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/CURRENT_STATE_AUDIT.md

Constraints:
- Pure read-only: inspect cited files as needed, do not modify repository source files.
- If the deliverable is user-facing (UI, copy, notification, prompt), include a clean 1:1 native-carrier sample before implementation.

Deliverable:
- Write the full design proposal and mechanical acceptance gates to `work/<slug>/DIVERGE_DESIGN.md` for co-design challenge with the coordinator.
```

### Mode B: Independent four-dimensional review

```markdown
Role: diverge (independent review, read-only)
Task: work/<slug>/

Required reading:
- work/<slug>/OWNER_ORIGINAL.md
- work/<slug>/DIVERGE_DESIGN.md
- work/<slug>/EXEC_RESULT.md
- <paths to real rendered outputs, screenshots, or built artifacts>

Review priority (strict descending weight):
1. Real-user experience, readability, and taste (inspect the actual rendered output directly, not just code).
2. Structural simplicity, low maintenance burden, and zero redundancy.
3. Alignment with verbatim user intent in `OWNER_ORIGINAL.md`.
4. Functional correctness, edge cases, and mechanical gate evidence.

Deliverable:
- Return PASS or REWORK with findings ranked by severity and exact file/artifact references.
```

---

## 3. Programmatic media brief (`art`, optional)

```markdown
Role: art
Task: work/<slug>/

Input (minimal distilled context only):
- Target visual/audio/3D goal: <concise aesthetic and functional goal distilled by coordinator>
- Reference assets / current renders: <exact image or media paths>
- Ready-to-run CLI / pipeline wrapper prepared by `exec`: <command and usage>

Constraints:
- Do not perform open-ended desktop GUI exploration or environment setup; request any missing tooling from `exec` via the coordinator.

Deliverable:
- Write output paths, key parameters, and before/after renders to `work/<slug>/ART_OUTPUT.md`.
```

---

## 4. Lightweight state handoff pack (`work/<slug>/handoff/<role>.md`)

Generate before retiring an idle or phase-crossing worker so a clean replacement instance resumes with minimal context cost:

```markdown
# State Handoff: <slug> (<role>)

- Goal: <one-sentence objective>
- Locked decisions: <bulleted consensus points with file references>
- Active / modified files: <exact paths and current state>
- Verification status: <what passed, what remains>
- Immediate next step: <exact starting action for the fresh worker>
```
