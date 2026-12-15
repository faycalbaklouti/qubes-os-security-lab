# JQ-EXP-U15-ver: judge for EXP-U15-ver-01-whonix-firewall-lockdown-pr

| Item | Decision | URL |
|---|---|---|
| `EXP-U15-ver-01-whonix-firewall-lockdown-pr` | posted, `[bug:low]` | https://github.com/Whonix/whonix-firewall/pull/23 |

The item passed all four gates. The user report is Whonix forum topic 23583, where a developer agreed an atomic swap is better for a failed restart. The patch is a minimal 20-line addition with the old commands kept as the fallback, with no overlap with #22 and no maintainer pacing request. The proof is live end to end on Qubes-Whonix 18 with the patched package built the way it ships. No ITL message in the Matrix inbox after 00:25 UTC. Signed head `2b646a40e9a0016deb399252d85bc564a7adf8c4` (C639016166787AC6, GitHub `verified: true`). No backport (the `bookworm` branch has been idle since April 2025).

Files: `done` record `JUDGE-QUEUE/done/EXP-U15-ver-01-whonix-firewall-lockdown-pr.md`, judged body `planned/pr-body.judged.md`, judgement `judgements/Whonix__whonix-firewall__lockdown-transaction.md`. Public action logged in ACTIONS.md (15:51 UTC). The local shallow clone `/tmp/opencode/JQ-EXP-U15-ver` was removed after the push. No Matrix post, no subagents.
