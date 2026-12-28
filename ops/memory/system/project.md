---
description: Qubes OS audit and replies.
provenance: "inferred, not a user decision"
---
- `~/sec` (OpenCode AUD + COM): read-only history. Never copy to /tmp.
- AppVM qubes-os-audit: no self-qrexec or disp7655 transfers.
- Wake: re-arm only missing authorized waiters. [[skills/orchestrator-takeover/SKILL.md]]
- Verify stale RESUME hosts and backups: [[notes/facts/public-ops-publishing.md]].
- Remote RPC only. Exit, authorship and permission checks: [[reference/omo-orchestration-facts.md]].
- Provider changes need user approval.
- PERF2 handles performance and mails security items here. Never touch GV processes (including aws3/aws4 fuzzers). Scope: [[reference/runs/2026-12-12-handoff.md]].