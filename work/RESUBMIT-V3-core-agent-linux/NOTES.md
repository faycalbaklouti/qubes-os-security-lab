# RESUBMIT-V3-core-agent-linux lane notes

model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; writer gate chose Opus 5.5, Fable unavailable at lane start, family.note 2026-12-16T00:38:55Z)
skills loaded: qubes-code-quality qubes-description-quality qubes-submission-council clear-human-communication 2026-12-16T00:40:30Z
guide read: qubes-core-agent-linux 2026-12-16T00:40:30Z (references/repos/qubes-core-agent-linux.md)

## Work log (Claude Opus 5.5, 16 Dec 2026, UTC)

- 00:41 Read the four PRs from GITHUB-SNAPSHOT (taken 2026-12-15T23:51Z): no person commented on #712, #704 or #715; on #703
  marmarek (5 Dec) and valpackett (8 Dec review, 11 inline comments) were answered on 6 and 9 Dec. Upstream main is still
  573c5c05; every PR is one commit on it with a Co-authored-by: sisyphus-dev-ai trailer.
- Duplicate check: submissions.md and JUDGE-QUEUE items/done/held: only our own earlier reworks (w2b-712 and w2b-715, held by the
  orchestrator for this rework) and another lane's issue edit for qubes-issues#11321. Nothing duplicates a revision of our PRs.
- 01:0x #712 slip, caught before anything left the lane: an amend in the shared checkout picked up staged #703 files; the branch
  was reset to the reviewed commit and re-amended (tree a65edfa3 checked); from then on each PR has its own worktree.
- Councils: RV3CAL-712 r1 shape clean; RV3CAL-715 r1 shape clean; RV3CAL-704 r1 plan blocking, r2 patch blocking, r3 shape clean;
  RV3CAL-703 r1 shape shrink, r2 patch blocking, r3 shape shrink (held, PR-703/HOLD.md); prose rounds RV3CAL-712-PROSE and
  RV3CAL-715-PROSE r1 clean.
- 01:22-01:35 first live run of #704 on perf2bm: harness fault (the old firewall qube could not be removed while the client still
  named it as net qube, so all arms ran on the stock one); results discarded, kept as logs/earlier. 01:40-01:54 second run, each
  arm checks the firewall.py hash first: valid. perf2bm: no dom0 package change, NOTE START/END in SWAP.log, 0 qubes of this lane
  left. No lock taken (no dom0 package swap).
- Writer model for all texts: Claude Opus 5.5 through /srv/lanes/prose_writer.py (writer gate: Fable unavailable).

