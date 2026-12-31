---
name: example-skill
description: Use when <specific trigger condition, e.g., verifying weekly backups, cutting a release, or auditing TLS certificates>.
---

# Example Skill

> Keep `SKILL.md` focused on trigger criteria, source-of-truth paths, and the core execution procedure.
> Place large reference tables, schemas, or catalogs in sibling `references/*.md` files and load them only when needed.

## References & Helpers

- Reference material (optional): `references/<topic>.md`
- Helper script (optional): `scripts/<helper>`

## Source of Truth

- Primary config or data location: `<path/to/file-or-service>`

## Procedure

1. **Inspect**: Read current live state from the source of truth before making changes.
2. **Execute & Verify**: Apply the required action and confirm results against direct command output or live state.
3. **Record**: Update `pulse.md` (`| last: YYYY-MM-DD` or follow-up status) and note significant outcomes in `diary/YYYY-MM-DD.md`.

## Constraints

- Preconditions and invariants that must hold before and after execution.
- Actions that require explicit user confirmation before proceeding.
