---
name: example-skill
description: Use when <the exact trigger, for example auditing weekly backups, preparing a release, or reviewing expenses>.
---

# Example skill

> Keep the entry `SKILL.md` focused on triggers, core workflow, and critical constraints.
> Move large lookup tables, historical archives, and low-frequency catalogs into sibling `references/*.md` files.

## Reference index

- Lookup table or domain catalog: `references/<topic>.md`
- Helper script, if any: `scripts/<helper>`

## Source of truth

- Primary data or config: `<path/to/file>`

## Procedure

1. Inspect: read current state from the source of truth before modifying anything.
2. Execute: apply the change and verify with direct command output or real rendered artifacts.
3. Record: advance the recurrence date in `pulse.md` (or remove a completed follow-up) and log key outcomes in `diary/YYYY-MM-DD.md`.

## Constraints

- Required preconditions and invariants.
- Confirmation boundaries for irreversible or external side effects.

## Known pitfalls

- Concise root-cause lessons verified in practice.
