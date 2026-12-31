# Pulse

<!--
  Read and updated on demand during autonomous wakeups, planning, and turn wrap-ups.
  - Follow-ups: active multi-step or deferred items with a target [YYYY-MM-DD] date.
    Remove completed items and log the outcome in diary/YYYY-MM-DD.md.
  - Patrols: recurring duties carrying cadence and a completion marker (| last: YYYY-MM-DD).
-->

## Follow-ups
- staging-tls-renew [2026-05-10]: Renew staging TLS certificate and verify HTTPS handshake -> skill:ops-tls
- upstream-pr-412 [2026-05-04]: Check maintainer feedback on upstream PR #412 -> skill:git-ops

## Patrols
- runtime-health [every: daily | last: 2026-05-01]: Verify disk headroom, trigger error counts, and recent backups -> skill:ops-health
- offline-dreaming [every: daily 04:00 | last: 2026-05-01]: Consolidate L1 events into L2 state cards in place and tidy workspace -> skill:dreaming
- backup-verify [every: Sun | last: 2026-04-26]: Verify off-site snapshot integrity and test sample file restore -> skill:ops-backup
- cost-review [every: monthly 01 | last: 2026-05-01]: Reconcile cloud infrastructure and API usage reports -> skill:ops-billing
