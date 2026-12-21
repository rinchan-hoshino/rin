---
name: example-skill
description: Use when <exact trigger condition — e.g. auditing weekly backups, preparing a release, or reviewing expenses>.
---

# Example Skill

> Keep each `SKILL.md` focused on one domain and under ~300 lines.
> Move large lookup tables into sibling reference files read only when needed.

## Source of Truth

- Primary data/config path: `<path/to/file>`
- Related script (if any): `scripts/<helper>`

## Procedure

1. **Inspect**: Read current state from the source of truth before making changes.
2. **Execute**: Perform the core steps cleanly and verify outputs.
3. **Record**: Update `pulse.md` (advance recurrence or close task) and log key facts in `diary/YYYY-MM-DD.md`.

## Constraints & Guardrails

- What must never be skipped or assumed.
- Any confirmation gate required before external side effects.

## Known Pitfalls

- Concise lessons distilled from past `Dreaming` passes (root-cause rules, not one-off patches).
