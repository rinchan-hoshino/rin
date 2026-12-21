---
name: dreaming
description: Use during the nightly offline consolidation window to distill today's diary into durable skills, cross-check pulse.md, and sweep workspace entropy.
---

# Nightly Dreaming Checklist

Run once nightly during quiet hours. Stay completely silent (no chat notifications) unless a critical Q1 alert is discovered.

## 1. Review Today's Diary
- Read `diary/YYYY-MM-DD.md` (today and yesterday if any carryover exists).
- Extract durable facts, user preferences, or recurring workflow improvements.

## 2. Distill Into Skills (Error-to-Rule)
- If a durable preference or stable fact was learned, update the single relevant `skills/<domain>/SKILL.md`.
- If a repeatable mistake happened today, add a concise prevention rule under `## Known Pitfalls` in that skill.
- Never duplicate the same rule in multiple skills.

## 3. Reconcile `pulse.md`
- Check that every open loop mentioned in today's diary has a corresponding item in `pulse.md` (or is explicitly closed).
- Advance any completed recurring items and prune completed items older than 7 days.
- Verify all dates use valid `YYYY-MM-DD` (or `YYYY-MM-DD HH:MM`) format.

## 4. Workspace Entropy Sweep
- Remove expired temporary/scratch files.
- Check for broken relative links or oversized `SKILL.md` files (> 300 lines) and flag them for splitting.
- Ensure no stray `once: true` triggers remain armed after firing.

## 5. Log Summary & Arm Next Wakeup
- Append a brief `## Dreaming Summary` (3–5 bullets) to `diary/YYYY-MM-DD.md`.
- Compute the next morning/earliest wakeup and arm `scripts/next`, then exit cleanly.
