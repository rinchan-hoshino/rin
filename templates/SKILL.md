---
name: example-skill
description: Use when <the exact trigger, for example auditing weekly backups, preparing a release or reviewing expenses>.
---

# Example skill

> One skill, one domain, under about 300 lines.
> Put big lookup tables in a sibling file that is read only when needed.

## Source of truth

- Main data or config: `<path/to/file>`
- Helper script, if any: `scripts/<helper>`

## Procedure

1. Inspect: read the current state from the source of truth before changing anything.
2. Do it, and check the output.
3. Record: update `pulse.md` (advance the recurrence or close the item) and log key facts in `diary/YYYY-MM-DD.md`.

## Constraints

- What must never be skipped or assumed.
- Any confirmation needed before an external side effect.

## Known pitfalls

- Short rules about root causes, added by dreaming passes.
