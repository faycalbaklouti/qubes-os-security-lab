# FINDINGS-EXP-U62: plan for the tracker pages

Problem: the audit of qubes-vm-update and the Qubes Update window (first run 15 Dec on bare metal, re-check 15 Dec in a
nested lab) has no page in the tracker. Every result goes in, and the older Finding 06(b) claim needs a visible correction.

## What the reader needs first

That no qube can push escape bytes or fake attribution into dom0 through the update tools, on 4.3.26 and `main`.
Then the two small non-security bugs, the refuted tray claim and the downgraded 06(b) half, each with its reason.

## Options

1. One proof folder for the whole re-check, with a section per finding. Fewer files, but the task asks for one folder per
   finding or tested claim, and a folder that mixes a bug, a clean result and a refuted claim is harder to link to.
2. One folder per finding or tested claim, each with the scripts it needs (chosen). This is how the tracker's earlier
   write-ups (exp-u56, exp-u57) and the re-check's own proof folders are laid out. Small scripts are copied into each folder.
3. No new folders, only links to the lane dirs. Not possible: they aren't public.

Chosen: option 2, four folders, plus docs/audits/exp-u62-2026-12-15.md and an in-place correction of Finding 06:
- `QubesOS__qubes-desktop-linux-manager__updater-64k-line-stall` (bug:low, `main` only)
- `QubesOS__qubes-core-admin-linux__vmupdate-no-progress-lost-stderr` (bug:low)
- `QubesOS__qubes-core-admin-linux__vmupdate-qube-output-filtering` (the no-security-issue claim, the 06(b) evidence,
  the qvm-run filter, qubes.NotifyUpdates, the own-log note)
- `QubesOS__qubes-desktop-linux-manager__updates-tray-vm-name-sets` (refuted)

No advisory page: no finding meets the security bar (the stall is availability of the window only, the stderr bug is
output formatting, the own-log note has no security impact).

## Decisions

- Screenshots: left out. The first run's full-screen captures show the lab's internal test qube names and another test's
  notifications; editing them would no longer be a real capture. The stall page says what the capture shows and why it
  isn't published (checked by eye: 75%, both rows ticked, Next greyed out).
- Scrubbing: test qube names get same-length role names, the probe marker becomes `TEST`, lane paths become
  `testrun`/`testrun-two`, the host name becomes `bm-host`, so every byte count in the results still matches. Boot IDs stay.
- Two `qubes-vm-update` PATH wrappers that attempt 1 rebuilt were removed: they weren't kept by the run, so the folder
  holds only verbatim files and the README says what the wrappers did and that they weren't kept.
- The first run's prototype arm (a patched window copy) wasn't kept: named as unreproducible, not as a fix.
- Facts re-checked at the current upstream heads (16 Dec): desktop-linux-manager main unchanged; core-admin-linux main
  moved to 3cddca7 without touching the cited code; 5bcf944 on no v* tag and not on release4.3.
- 06(b) correction: keep the original sentences; add a dated "Correction, 16 December 2026" note under the Finding 06
  heading and one dated sentence in the table row (the tracker's dated-note convention). The re-check's draft said to
  apply it silently; the task asks for a visible correction, so the task wins.
- Already-covered items link to our open PRs (#250, #363), qubes-issues#9449, the existing agent-archive proof and
  audit/phase1/core-admin.md. The verifier's claim about desktop-linux-manager#210 couldn't be confirmed and is left out.
- Council: one prose round on the Markdown part of the diff with a fact sheet (the raw logs are verbatim copies, checked
  mechanically), as the EXP-U56 lane did.
- Maintainers' preference: n/a (tracker pages); the tracker's own conventions decide (exp-u57 page layout, style-check
  --kind issue clean, Models used line plus Written with AI assistance).

Writer: anthropic/claude-opus-5-5 (the writer gate moved this lane from Fable 5.2 at start; see family.note).
