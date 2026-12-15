# EXP-U12-ver-pdf-output-symlink: HELD (judge JQ16-U12)

Not posted. Pacing call (rules 7d/7e, ben: "Less PRs, but more quality"):
- Our PR QubesOS/qubes-app-linux-pdf-converter#67 ([bug:low], opened 12 Dec 10:06 UTC) is still open with no
  maintainer comment or review (only codecov). The repo has 3 open PRs, one of them ours from today.
- This item is [bug:low] too (agree with the lane): it needs an archive with a `<name>.trusted.pdf` symlink unpacked
  in the calling qube (qvm-copy can't deliver it), and the written content is the converted PDF, not chosen bytes.
  No urgency that justifies a second low-priority PR in the same small repo on the same day.
- The patch itself looks fine from the maintainer view (6 lines in Job._start, unit test fails on main / passes with
  the fix, live before/after in proof 8f1e5ad2, no conflict with #67). Nothing to rework.

Unblock: any maintainer reaction on #67 (merge, review, close), or a maintainer asking for it. Then re-check main
(still 7ea66b6b668d?), apply fix02-main.patch, sign with C639016166787AC6, post pr02-body.md (already near the
standard: lead sentences, table, one live-run fold; keep the #67 sentence only if #67 is still open).
