# Pulse

<!--
  Read on demand during scheduled wakeups, task planning, or turn wrap-up (not injected on every turn).
  Keep three ledgers orthogonal: scheduled agent work here, manual human errands in your personal to-do app,
  and well-timed conversational reminders in an optional deferred-mention queue.
  Every non-daily fixed-clock item must carry a machine-verifiable YYYY-MM-DD date.
  Delete one-off follow-ups once they reach a terminal state (record outcomes in diary/YYYY-MM-DD.md).
-->

## Follow-ups
- staging-tls-renew [next: 2026-05-01]: Renew staging TLS certificate and verify HTTPS handshake -> skill:ops-cert
- upstream-pr-check [next: 2026-04-22]: Check maintainer feedback on PR #412 -> skill:ops-git

## Patrols
- morning-brief [every: daily 08:30]: Check calendar, urgent inbox items, and overdue tasks -> skill:daily-brief
- pulse-edge-watch [every: 30m daemon]: Run zero-token local health and external state diff checks -> skill:ops-health
- core-selfcheck [every: daily | last: 2026-04-15]: Silently verify runtime health and quota status; investigate only on real faults -> skill:ops-health
- offline-dreaming [every: daily 04:00 | last: 2026-04-15]: Run scheduled full-drain offline L1->L2 consolidation, L0 summary refresh, and workspace sweep -> skill:dreaming
- backup-verify [every: Sun | last: 2026-04-12]: Verify off-site backup integrity and test sample restore -> skill:ops-backup
- budget-review [every: monthly 25 | last: 2026-03-25]: Reconcile recurring subscriptions and cloud spend -> skill:finance-review
