# RESUBMIT-CODE-gui-agent-windows: lane notes

Lane host aws2 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330). Model: Claude Opus 5.5
(anthropic/claude-opus-5-5; the writer gate found Fable 5.2 unavailable at start, see family.note on aws2),
with short provider-retry hops to ai-gateway-anthropic/claude-opus-5-5 (same model, other route).

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T13:52:46Z
guide read: qubes-gui-agent-windows (references/repos/qubes-gui-agent-windows.md e6f8e339, families/windows.md) 2026-12-15T13:52:46Z

## Inputs read
- GitHub snapshot taken 2026-12-15T12:04:29Z: QubesOS__qubes-gui-agent-windows__15.json/.diff, __16.json/.diff.
- DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), JUDGE-QUEUE/README.md.
- Tracker: docs/submissions.md (rows for #15 bug:mid, #16 bug:low), proofs/QubesOS__qubes-gui-agent-windows__15/README.md,
  patches/verified/expansion/v3-windows-gui/README.md, reproducers/trace49-qwt-wine10/README.md.
- RESUBMIT-ATTRIB/attribution.json (who wrote what), L7/L7b SUMMARY.md (end-to-end runs).

## Upstream state
- QubesOS/qubes-gui-agent-windows master = e32cf3a072f760793d6d1440830a6216ca95faf8 ("version 4.2.3", 2026-12-08),
  fetched from GitHub 2026-12-15 13:5x UTC. Both PRs are one commit directly on it.
- #15 head 582914b63b483b152e00bcb162e5f7d548975f27: 6 files changed, 20 insertions(+), 15 deletions(-).
- #16 head dc8ae589b996051196587172613a72ddc943ce24: 1 file changed, 6 insertions(+).

## Thread state (snapshot)
- #15: omeg CHANGES_REQUESTED 2026-12-10 16:50 (registry write in SetVideoMode(), capture path owns active
  dimensions, NUM_PAGES instead of ALIGN/FRAMEBUFFER_PAGE_COUNT, capture context size in SendWindowCreate);
  our revision 16:54, reply 16:55; omeg APPROVED 18:48. Body rewritten 12 Dec 19:40 with the live proof. No later
  maintainer comment.
- #16: omeg CHANGES_REQUESTED 2026-12-10 16:11 ("The check should be in HandleKeypress() though"); our revision
  16:13, reply 16:14; omeg APPROVED 16:19. Our CI comment 14 Dec 04:42 (builder vchan timeout). No later
  maintainer comment.
- Nobody asked for a change after the approvals, so no reply_file for either PR.

## Duplicate check
- docs/submissions.md, JUDGE-QUEUE items/claimed/done/held: only CT-20261214-QubesOS-qubes-gui-agent-windows-16
  (the CI comment, done). No other RESUBMIT item for this repository. Nothing to stop as a duplicate.

## Progress (UTC, 15 Dec)
- 14:13 Re-derived both changes in clean worktrees of e32cf3a0 from the bug and omeg's review: trees equal the PR heads
  (#15 8c306695, #16 28c40f81). Decision: keep both.
- 14:22 Found council round-1 records for these item IDs from 13:17; stopped my own runs before they wrote results and
  restored the folders from the lab host's intact copy. Source: the memory reflection run of this lane (an unsupervised
  copy of the session, 13:13-13:28, 64 tool calls). It also ran a live test on perf3bm (qube e2e-rcga-win). Harm check
  and cleanup in TRACKER-NOTES.md item 3; qube and files removed 14:39, reflection supervisor stopped.
- 14:45 Answered every round-1 point in round-1/RESPONSES.md for both items; choices recorded in PLAN.md.
- 14:51 Round-2 shape rounds started (#15 author Gemini 4 Carbon, #16 author Claude Opus 5.5); queued behind the shared
  critic slots (44 critics running at 15:1x).
- 14:56-14:58 Three-arm Wine harness for #16 on aws3 (real HandleKeypress/SynthesizeKeycode of base, head, reverted):
  head ignores 0x100 and 0x41414141 with the warning, base and reverted read past the table (0x58 sent, access
  violation). aws3 job dir and image removed. Proof folder prepared: proof-for-publish/QubesOS__qubes-gui-agent-windows__16.
- Found: the published Trace 49 Wine results are for the first versions of both PRs, not the heads; #16's head CI is
  red (builder timeout, pipeline 3181574802), #15's green (pipeline 3181760946); on aws2 `ssh aws4` lands on aws2.

## Warnings answered
- #15 commit-msg WARN prefix: `gui-agent:` is in the repository's own log. WARN wrap: one 73-character body line; not
  worth a force-push of an approved, signed commit with an unchanged tree.
- #15 shape WARN size 35: 6 lines fix the grants call, the rest are the three changes the maintainer asked for.
- #16 commit-msg WARN prefix: `vchan-handlers:` follows the file-name prefixes in the log (`capture:`, `watchdog:`).
- Proof README (#16) style-check --kind issue: 0 failures; the one [high] WARN (semicolon) fixed.
