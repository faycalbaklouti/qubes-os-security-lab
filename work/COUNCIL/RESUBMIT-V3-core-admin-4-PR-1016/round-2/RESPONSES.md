# Responses, RESUBMIT-V3-core-admin-4-PR-1016 round 2 (shape)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Verdict: ship, no blocking point. Tree judged: 8e99ab47c6b7a3ba9fb8089619dd075f93744a87. Diff before and after this round: 5 files changed, 118 insertions(+), 1 deletion(-) (unchanged).

## NON-BLOCKING

1. Smallest fix: agreed, nothing to remove.
2. Ownership, the timeout in both scripts: kept, as the critic says (separate processes, one reaps itself, one through the context manager).
3. Helpers searched: no shared timeout helper exists; nothing to reuse.
4. Tests kept, with registration and packaging.
5. Behaviour beyond the bug: a client that would finish after more than 20 s is now rejected. Kept on purpose: a normal answer took about 0.5 s in the live run, and qrexec-client gives up by itself at 10 s when it can't connect. FACTS.md states the limit and the pipe-buffer case.
