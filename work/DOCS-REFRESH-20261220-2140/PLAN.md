# DOCS-REFRESH-20261220-2140: plan

## Problem

After the last refresh (20 December 2026, 15:36 UTC; published as `9ad238679`), three public events and one earlier merge left tracker pages old or incomplete:

1. QubesOS/qubes-core-qrexec#263 (`sec:mid`): at 21:02:06 UTC we answered marmarek's question ("`self.target` as in the non-remote case?") in his review thread: "No, the relay finds a RemoteVM only by its name, and `self.target` stays a UUID after an `allow target=uuid:...` rule. The relay would refuse the call, and the UUID redirect test in this PR fails, so I kept the name." The code is unchanged. Pages say only that he requested changes.
2. fwupd/fwupd#11617 (`sec:low`): at 20:52:35 UTC hughsie requested changes, with one inline comment on the PR's `openssl cms -verify` call: "yet another external tool seems kinda crazy". At 21:40:22 UTC we agreed that dom0 shouldn't need OpenSSL or `jcat-tool verify`, and asked whether the experimental `update-heads` command should read its release from metadata fwupd has already verified, or be removed. Pages stop at his 19 December comment, and the folder 04 index says "A maintainer replied."
3. QubesOS/qubes-gui-agent-linux#282, the fix for the Arch template updates of our #11425 (`bug:mid`), was merged into `main` by marmarek at 14:48:25 UTC. No refresh caught it, because the pull request isn't ours. `release4.3` is still `a7528d1`, and R4.3 `current` and `current-testing` still have only qubes-vm-gui 4.3.21-1. At 20:56:06 UTC we commented on #11425 with a new proof page (`proofs/QubesOS__qubes-issues__11425-r43-still-fails/`): `pacman -Syu` still fails on R4.3. WORKAROUNDS §26 still says "PR #282 is open and targets `main`".

No merge, close, new finding, lane verdict, package upload, QSB or XSA in the window (NOTES.md).

## Options

A. Status pages only: WORKAROUNDS §26, the upstream-status rows of #263 and #11617 (and its check time), advisory 20's fix section, advisory 08's fix state, folder 04's row of #11617.

B. A, plus the README's "20 December 2026" entry: the #263 answer as one sentence, a paragraph each for the fwupd review and for #282 with the R4.3 state.

C. B, plus folder 04's line "those on GitHub again on 19 December" moved to 20 December, because its #11617 row now carries a 20 December state. Every GitHub row there was checked on 20 December: six in the snapshot of 21:07:54 UTC (open, no reply), heads#1600 by the API at 21:52 UTC (open, last updated 2024).

D. C, plus edits to the Arch proof page of 18 December. It claims no state for #282, so nothing there is wrong.

## Trade-offs

- A leaves the 20 December entry with three of the day's events, while the 19 December entry carries hughsie's first reply and the 18 December entry calls #282 open. A README reader would not learn that R4.3 users still need the workaround.
- B repeats facts of the status pages, as earlier entries do. It adds about 80 words to the README.
- C changes a line that is still true as written. Without it, folder 04 shows a 20 December state under a line that says GitHub was last checked on 19 December.
- D edits a dated test record for no reason.

## Choice: C

- advisories/WORKAROUNDS.md §26, "Permanent fix": #282 was merged into `main` on 20 December 2026. On 20 December R4.3 `current` and `current-testing` still had only `qubes-vm-gui` 4.3.21-1, and the update still failed (link to the new record). The rest stays.
- advisories/UPSTREAM-STATUS.md: the check time "and 21:52 UTC" (or the time of the last GitHub check); the #263 row adds our answer in one sentence; the #11617 row adds the review, the quote and our answer. No state changes, so no count changes: both stay "fix under review", as #999 and #712 do with changes requested.
- advisory 20: the Upstream row adds "and the audit answered the same day"; the fix section adds one paragraph with the answer and a `[reply263]` link.
- advisory 08: the fix state adds the 20 December review, the quote and the answer; the model line names the review of the 20 December fix state.
- folder 04 README: row 08 "A maintainer replied." becomes "A maintainer requested changes on 20 December."; the check line moves to 20 December.
- README "20 December 2026": the #263 paragraph gains the answer; a new paragraph for the fwupd review after it (the two reviews of our fixes first, as in the 19 December entry); a paragraph for #282 at the end (a bug, after the security items, as in the 18 December entry). New link definition `[proof-arch-r43]`.
- Added before round 3, because it happened during this lane: at 22:07:45 UTC the judge pushed our revision of QubesOS/qubes-core-agent-linux#712 (`sec:high`), which drops `--gpgdir` as marmarek's review asked, and our reply in his thread followed at 22:20 UTC. Same pattern as #263: one dated sentence where the pages stop at his review (the upstream-status High row, advisory 53's fix section with its status date and model line, WORKAROUNDS §20), and a first paragraph in the README's 20 December entry, since it is the day's only `sec:high` item. No state changes: "open, changes requested" stays true until he reviews again.
- Not changed: WORKAROUNDS §25.4 (the fix is still not installable; "marmarek requested changes" stays true), folder 02 row 20 and README section 2 ("open, changes requested" stays true), the dated entries of 18 and 19 December, the Arch proof page, proofs/README.md (the publisher added the new row), docs/submissions.md (generated), docs/audits/exp-u48-2026-12-14.md (dated record).
