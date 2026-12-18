# Round 1 responses (author: Claude Opus 5.5, lane DOCS-PROOFS-08-A2)

Critic: GPT 6.3 Astra (cut and reader), as council.py recorded. Result: clean, 0 open reader points. The cuts were applied
to the README sources by hand with `checks/apply_r1.py` in the lane folder. `git diff --shortstat` before the round: 26 files
changed, 1025 insertions(+), 391 deletions(-). After: 26 files changed, 1030 insertions(+), 392 deletions(-). The five added
lines are the three answers to reader points a, c and d below, which each need one sentence.

## Cuts

Accepted as written: 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 19, 20, 23, 24, 27, 28, 29, 33, 34, 35, 36, 37, 38, 39, 41, 42,
43, 45, 46, 47, 49, 50, 51, 53, 54, 55, 57, 61 (numbered in the order of the round's cut list).

Accepted with a change:

1. "Both fixes were tested ..." became "Both qrexec fixes were tested ...", so the first sentence names what the fixes are for.
13. and 14. "Both patches" became "Both patch versions": v1 and v2 are two versions of one patch.
17. The second sentence keeps "the run of the issue's steps", because the steps alone don't show anything; their run does.
18. "An ampersand leaves the row empty" became "An ampersand in a name leaves the row empty".
21. "Part 4 covers" kept "of the log", because the page has several logs.
22. The cut dropped that the run used the real official template. Restored: "the traffic leaving the real template, run as a NetVM".
25. "with conntrack-tools alone" became "that happens to have conntrack-tools, but not python-daemon", the case of the base page.
26. The cut dropped that the build folder is not in this proof folder, which is the reason for the link. Restored, and the
    second possessive became "the ebuild of the template" (W12).
30. Restored "real": the base page says the real qubesbuilder installer target ran.
31. "makes the target stop the build" became "makes the target fail and stops the build": the target exits 2.
32. Restored "the real `install.sh`" and "an earlier version of the fix", both facts of the base page.
40. "EXPIRE shows the time left" became "Its EXPIRE column shows the time left", so the sentence still points to the listing.
44. "The fix is merged." was deleted, and the next sentence now starts "The fix went out as", so it keeps its subject.
48. Restored "as before": the check is a regression check against the stock behaviour.
52. Kept "is reached": the error happens before the call, not inside it.
56. Not deleted. "Found by reading the code" is the reason the finding stays in the tracker (qubes-devel steer: code-analysis
    bugs without a user report stay in the tracker). It is now one clause of the next sentence.
58. Restored "was not sent upstream": that is the correction of the base page, which called the commit ready to sign.
59. Not deleted as a whole. Without it the bullet doesn't say why the maintainers' answer matters for this change. It is now
    one short sentence: "That is what this change does, as a policy choice rather than a fix."
60. "There is a trade-off" became "The change also has a cost", which the next sentence names.

## Reader

5a. 11392, "installed in dom0" although dom0 was mocked: fixed. The cell says "the payload is installed", and one sentence
    says that installed means the mocked copy step wrote the script into the harness, with a link to the live record of the
    revision, where the script landed in `/usr/bin` of a real dom0.
5b. 11378, the precondition: added to the lead. The bad name only reaches the script when a policy rule allows such an
    argument, and the shipped policy allows only specific ones (from the base page's "What was not tested live").
5c. 11391, "refused": the table now says "rejected", the word of the log, and one sentence says that rejected means the
    target fails with make exit code 2 and stops the build, while the downloaded file can stay in the cache directory.
5d. 156, "both commits": one sentence after the commit list says that "both commits" means the two code commits, 2 and 3.
    The packages were built from an earlier version of those two commits (tree `11e4dbf9`), as the page says.
5e. Links: `render_md.py --check` reports 0 broken links or anchors on all 26 pages. The revisions named on each page come
    from that revision's own record, the snapshot or the GitHub API (SUMMARY.md lists the sources).

6. Skimmed sentences:
   - The file provenance sentence and the scrub sentence stay, shortened by cuts 4 to 6. Each page is read on its own,
     from a link, and the sentences say that the logs are unchanged except for scrubbing.
   - The KSM sentences stay: the workspace rules require every proof to state the KSM state of the machine.
   - "Before that, dry run 1 had set the property ..." (9279): deleted. It repeated row 1 of the table.
   - fw-apply-ok clean-up and display notes (closed prompts, DPMS): kept. The brief requires keeping every fact, and these
     record what was done to the machine around run 2. The two sentences about the cropped screenshots of run 1 became one.
   - The closing disclosure stays on every page, as the round's instructions say.

7. No PR body is involved; these are proof pages without a "Testing and verification" fold.

## Screenshots given as context

The 11379 before and after renders have the same file name, `desktop-light.png`, so council.py kept only one of them in
`inputs/`. The critic saw the after render of 11379 and the phone render of 11387.
