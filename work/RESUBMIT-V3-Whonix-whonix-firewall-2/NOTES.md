# Lane notes: RESUBMIT-V3-Whonix-whonix-firewall-2

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:38:50Z
guide read: no repository guide for Whonix/whonix-firewall (none in qubes-code-quality/references/repos/ on aws2, none in STYLE-*/repos/ on aws; checked 2026-12-16T06:38:50Z); conventions from the repository's history, CONTRIBUTING.md and .github/workflows/local-firewall-tests.yml
writer model of this session: anthropic/claude-opus-5-5 (PI_MODEL; writer gate: Fable unavailable at start)
PR #23 read from GITHUB-SNAPSHOT (taken_at 2026-12-16T06:16:18Z): open, head 2b646a40, 0 comments, 0 reviews; head commit carries Co-authored-by: sisyphus-dev-ai.
Earlier code: 2b646a40 (lane EXP-U15-ver, no session record on aws2) and the w2 revision (RESUBMIT-CODE-Whonix-whonix-firewall-w2, no transcript on aws2): both unverified, so the code is written again in this session.
## 2026-12-16 progress (Claude Opus 5.5)
- Code rewritten in this session: commit 39a826a4, tree 1d3272632fc8c6efa5de4444a84ae520116e4954; council rounds 1 (plan), 2 (patch), 3 (shape: ship).
- Duplication count, lockdown statements: 1 place on base, 2 on the old head, 1 on the revision. Shortstat 20/0 -> 4/1.
- Live run on the main lab done 07:18-07:48 UTC; all throwaway qubes removed (SWAP.log END 07:50:34Z). An aborted attempt on e2e1-lab2 was cleaned up as well (END 07:04:42Z).
- Body: prose_writer.py (clean session) -> lane edits (folds, disclosure, checklist removed) -> cut-only round, clean -> final body = cut-body.md.
