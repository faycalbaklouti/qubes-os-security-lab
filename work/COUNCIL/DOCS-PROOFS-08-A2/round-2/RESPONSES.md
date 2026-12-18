# Round 2 responses (author: Claude Opus 5.5, lane DOCS-PROOFS-08-A2)

Critic: GPT 6.3 Astra (cut and reader), as council.py recorded. Result: clean, 0 open reader points. The reader's questions
still led to five fixes, so round 3 reviews the result. Edits applied with `checks/apply_r2.py`. `git diff --shortstat`
before: 26 files changed, 1030 insertions(+), 392 deletions(-). After: 26 files changed, 1027 insertions(+), 393 deletions(-).

## Cuts (numbered in the order of the round's list)

Accepted as written: 1, 2, 3, 4, 5, 7, 9, 12, 13, 15, 16, 18, 20, 22, 25, 26, 27, 29, 30, 31, 33, 35.

Accepted with a change:

6. and 8. "is in part 6 of [trace 66]" would point at the trace's own "PART 2" heading, because part 6 is a section of its run
   report. Both pages now say "section 6 (or 1) of the run report in trace 66", as the 11373 page does.
23. The sentence about the unused cropped screenshots was deleted instead: the reader skipped it, and it holds no result.
32. Kept "consistency": the record held it as a consistency change between ask and allow mode.
34. Not deleted: without a lead-in the next sentence doesn't read as a cost of the change. It now reads "The change also
    removes the dom0 answer, which has a use."

Rejected:

10. "with conntrack-tools but without python-daemon" drops "happens to have", which says that this is a template that got
    conntrack-tools for another reason; the base page says the same.
11. "stored separately" doesn't tell a reader that the build folder is missing from this proof folder, which is the point.
14. "the target ... still lists it in the cache directory" is wrong: the target fails, and the harness lists the directory.
17. "shortened ... here and in the script that ran" reads as if the run used the short name. The base says the script is the
    one that ran, with the name changed afterwards.
19. "with tree `04cb1399`" drops that this is the tested tree, which is why the status line is there.
21. "supplied ... figures below" is ambiguous between numbers and images.
24. "rejects its own suggestion" is not what happens: the dialog shows the suggestion, and its validator undoes edits.
28. "left both states unchanged" is wrong: the qube stays unchanged, not the Salt states.

## Reader

5a. Quoted results, links, statuses: every added fenced block was found verbatim in a log of its folder by `guard.py`,
    `render_md.py --check` reports 0 broken links on all 26 pages, and the statuses come from the sources in SUMMARY.md.
5b. #11413, the installer PR: QubesOS/qubes-anaconda-addon#31 runs `lvmdevices --refresh --update` when the devices file is
    missing (its diff, GitHub API), the command that made the valid file of case 4, not `touch`. The page now says so, and
    still that the PR was not built or tested here.
5c. #11395: right. The test depends on when a rule expires. The KSM cell now says KSM doesn't matter because the test checks
    when a rule expires, not timing performance or memory, close to the base's "it does not matter for this test".
    "Checked by eye" now reads "An AI agent inspected all PNGs and several video frames visually", which agrees with the
    disclosure.
5d. sys-gui-gpu: the lead now says the rendered policy gives the prompt two targets, and that no prompt was shown because no
    GPU was passed through.
5e. 11380-11381: the source of the harness tests is not in the tracker (git grep over the whole tracker; a search of the lab
    host's run folders timed out without a hit). The page now says that the source is not published, and it keeps "by its
    name".

6. Skimmed sentences: provenance, scrub, KSM and disclosure sentences stay, for the reasons of round 1. Deleted: "The logs
   have seven sections, from the build to pylint." and "In the run, `N` was 6." (the lead already names `loop6`). The
   unused-crops sentence is gone (cut 23). The fw-apply-ok clean-up and display notes stay: they record what was done to
   the machine around the run.

## Two fixes from the style check, folded into this revision

- 9279: the first sentence ended in the package name ("lead" warning). The name is now its own sentence.
- linux-utils 156: the disclosure sentence was flagged as long (S6). It is shorter now.
