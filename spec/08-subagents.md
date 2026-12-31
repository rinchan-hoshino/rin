# 08 · Asynchronous Subagent Collaboration

## Problem

A persistent conversational agent faces an unavoidable conflict between **responsiveness** and **depth**:

1. **Turn Blocking**: Deep engineering tasks — refactoring a multi-package codebase, running an integration test suite, or researching twenty technical sources — can take five to twenty minutes. Running them inline inside the primary session leaves the agent deaf to live chat or voice queries until the job finishes.
2. **Context Pollution**: Exploration generates tens of thousands of tokens of raw file reads, compiler errors, stack traces, and intermediate retries. Keeping all of that transient noise inside the primary session bloats context, degrades conversational recall, and accelerates window rotation.

Module 08 keeps the **primary session lightweight and always responsive**, delegating heavy, parallel, or specialized work asynchronously to **isolated background subagents** that return concise plain-text conclusions and terminate cleanly.

---

## Architecture Overview

```mermaid
flowchart LR
    MAIN["Primary Session (Conversation, Memory, Orchestration)"]
    SUP["Subagent Supervisor"]
    W1["Worker Subagent (Fresh Isolated Context)"]
    REV["Zero-Context Reviewer (Optional Cross-Check)"]
    Q["Unified Event Queue (01)"]

    MAIN -->|"1. spawn(brief, workspace_mode) -> task_id"| SUP
    SUP -->|"2. launch fresh CLI process"| W1
    W1 -->|"3. commit / produce artifact + summary"| SUP
    SUP -.->|"4. optional independent check"| REV
    REV -.->|"verdict + findings"| SUP
    SUP -->|"5. enqueue concise receipt & destroy worker"| Q
    Q -->|"6. priority 20 callback turn"| MAIN
```

---

## 1. Clear Separation of Responsibilities

| Dimension | Primary Session | Background Subagent |
| :--- | :--- | :--- |
| **Lifespan** | Long-lived across hours/days (managed by Module 01). | Ephemeral: created for one bounded task, destroyed immediately upon completion. |
| **Context Window** | Lean root instructions, active user dialogue, and recalled L2 state cards. | Fresh zero-history context containing only root engineering rules and its specific task brief. |
| **Direct Work Scope** | Live conversation, intent clarification, memory updates, `pulse.md` / `jobs/` scheduling, and quick 1–2 step lookups. | Multi-step coding, test/build loops, deep document analysis, broad web/literature synthesis, or parallelizable batch subtasks. |
| **External Messaging** | Owns user communication via Module 06 (`say`) and Module 07. | Never messages external user channels directly; reports solely back to the supervisor via its completion receipt. |

---

## 2. Asynchronous Delegation Lifecycle

### Step 1: Non-Blocking Spawn

When a user request or autonomous pulse item requires substantive execution, the primary session invokes `subagent.spawn` with a self-contained brief and immediately receives a `task_id`:

```json
{
  "name": "billing-webhook-ed25519",
  "cwd": "/Users/alex/src/billing-api",
  "isolation": "worktree",
  "timeout_sec": 1200,
  "brief": "Migrate webhook signature verification in internal/webhook/ from HMAC-SHA256 to Ed25519 while keeping dual-verify fallback during key rollover. Add unit tests covering valid, expired, and tampered signatures. Run `go test ./...` and commit on a clean feature branch without pushing."
}
```

Because `subagent.spawn` returns at once (`{"task_id": "sub_01J8Z9R2", "status": "running"}`), the primary session can send a brief acknowledgment to the user if appropriate and return to `idle` — remaining completely responsive to new messages while the subagent compiles and tests in the background.

### Step 2: Workspace Isolation for Concurrent Writers

When multiple subagents (or a subagent and another local tool) operate on code repositories concurrently:

- **Read-Only Tasks** (research, code audit, review) run directly against the target directory (`"isolation": "none"`).
- **Mutating Tasks** run inside an isolated Git worktree or dedicated branch clone (`"isolation": "worktree"`) so parallel workers never clobber each other's uncommitted edits or index locks.

### Step 3: Concise Plain-Text Receipt & Immediate Teardown

While running, the subagent writes its full tool-call transcript to `state/subagents/<task_id>.jsonl` for optional human or post-mortem inspection. When the subagent terminates (success, failure, or timeout), the supervisor:

1. Extracts the subagent's final **concise plain-text report** (typically 10–40 lines covering what changed, commit SHA or branch/worktree path, exact verification commands run and their pass/fail summary, and any open questions or blockers);
2. Pushes a `"source": "subagent"` event (`priority: 20`) containing that plain-text summary into the Unified Event Queue (Module 01);
3. **Destroys the subagent process** immediately (and cleans up temporary scratch resources once changes are merged or archived), ensuring zero idle daemon sprawl or stale context reuse across unrelated assignments.

Example queued subagent receipt payload:
```json
{
  "task_id": "sub_01J8Z9R2",
  "name": "billing-webhook-ed25519",
  "status": "completed",
  "duration_sec": 184,
  "worktree": "/Users/alex/src/billing-api/.worktrees/sub_01J8Z9R2",
  "branch": "feat/webhook-ed25519",
  "commit": "9c4e1b2",
  "summary": "Implemented Ed25519 primary signature verification with configurable HMAC-SHA256 fallback in internal/webhook/verify.go. Added 7 table-driven tests in verify_test.go covering dual-key rollover, replay timestamp bounds, and malformed signatures. Verified: `go test -race ./...` passed (14 packages, 0 failures).",
  "log_path": "state/subagents/sub_01J8Z9R2.jsonl"
}
```

---

## 3. Zero-Context Independent Verification

When an author subagent writes complex code, designs an architecture, or modifies critical logic, asking the same session to review its own work suffers from strong confirmation bias — its context is already anchored on every assumption it just made.

For high-stakes deliverables, the primary session (or supervisor pipeline) spawns a **Zero-Context Reviewer Subagent**:

1. **Clean Slate Input**: The reviewer starts in a fresh context window and receives **only**:
   - The original user requirements / acceptance criteria;
   - The resulting diff, commit, or artifact produced by the author;
   - Access to run the repository's test suite, linters, or reproduction scripts directly.
   It never reads the author subagent's internal reasoning transcript.
2. **Evidence-Based Verdict**: The reviewer exercises edge cases, checks invariants, and returns a short plain-text verdict (`PASS` or `CHANGES_REQUESTED` with concrete file/line findings and reproduction steps).
3. **Fresh Targeted Fix**: If changes are requested, a fresh worker applies the targeted fix against the committed branch and re-verifies before the primary session lands the result and reports back to the user.

---

## Minimal Implementation Checklist

- [ ] Non-blocking `subagent.spawn`, `subagent.status`, and `subagent.cancel` primitives managed by a local supervisor.
- [ ] Optional Git `worktree` isolation for concurrent mutating tasks.
- [ ] On-disk transcript logging (`state/subagents/<task_id>.jsonl`) decoupled from the concise plain-text summary sent to the primary session.
- [ ] Automatic enqueueing of `"source": "subagent"` (`priority: 20`) completion receipts into Module 01 and immediate teardown of finished worker processes.
- [ ] Reusable brief pattern for spawning an independent zero-context reviewer on critical deliverables.
