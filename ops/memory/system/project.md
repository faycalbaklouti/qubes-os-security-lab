---
description: Qubes OS audit and replies. Active workspace, recovery and scope.
provenance: "inferred, not a user decision"
---
- `~/sec` (OpenCode AUD + COM): read-only history. Never copy to /tmp.
- AppVM qubes-os-audit: no self-qrexec or transfers with retired disp7655.
- `/tmp/opencode/completion-20261212/`: ACTIONS.md, ORCH-NOTES.md, rules, ops/RESUME.md §8. On wake re-arm only missing authorized waiters per ops/omo-always-on.json: [[skills/orchestrator-takeover/SKILL.md]].
- RESUME hosts stale 2026-12-27. Check `TRACKER_HOST`, `~/sec/ledger/lane_hosts.map`, mirrors and runner backups separately: [[notes/facts/public-ops-publishing.md]].
- Per-file: remote RPC, not print. Check routes, truncation, idle drivers, final STATUS and each decision. Verify writer/reviewer families in transcripts after driver and child exit: [[reference/omo-orchestration-facts.md]].
- Provider changes need user approval.
- Tool permissions: "default all allow" (user 2026-12-14). No external-directory prompts.
- PERF2 handles performance and mails security items here. Never touch GV processes (including aws3/aws4 fuzzers). Scope: [[reference/runs/2026-12-12-handoff.md]].