# Context for the patch round on QubesOS/qubes-core-admin#1000

You may read these paths on this host. Do not modify anything under them.

- The artifact is `git format-patch` of commit 2d3f70a8329bc4b90826b7016fc5c35cb9c5ee49 (tree f8a23152675d8f26384a7054a3f8053ad809068f), one commit on upstream `main` 54618967. It is checked out at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-1000; upstream `main` is at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-main.
- It replaces the pull request's current single commit 50ef69c4 (219 added lines): /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1000/pr-current.diff
- The plan with its recorded decision, and the author's answers to round 1 (plan): PLAN.md and RESPONSES.md in the inputs.
- Three unit arms (`./run-tests qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py qubes/tests/firewall.py`): /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1000/unit-arms/arms.txt. The new test fails on the base with only the test file added, passes on the commit, and fails again with `qubes/vm/dispvm.py` reverted.
- The repository's CI commands (`.gitlab-ci.yml`: `./run-tests`, pylint, mypy, `black -l80 --check`) on this commit in a Fedora 41 container: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1000/ci-head/ (exit-codes.txt, tests.log, pylint.log, mypy.log, black.log). The same on `main`: /srv/lanes/RESUBMIT-CODE-core-admin/work/ci/main/. Result: 1073 passed against 1072 on `main`; the same 50 failed or errored test ids on both (storage and pool tests the container can't run: no loop devices, no mkfs.btrfs); pylint 10.00/10; mypy no issues; black leaves every file unchanged.
- Our gate's diff numbers for this commit: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1000/shape-after.txt (for the old head: shape-before.txt).
- The run of the plan's option B (unconditional save) that broke 16 existing tests: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1000/proto-B-unconditional/failed-ids.txt
- The linked issue (ours, no comments): /srv/lanes/RESUBMIT-CODE-core-admin/work/live2/qi-11318-issue.json
- Not done yet, on purpose: the live run on the built package (stock, patched, reverted, and the must-keep-working list) is repeated on this tree after this round. The published proof covers the old head: /srv/lanes/RESUBMIT-CODE-core-admin/work/proofs-pub/QubesOS__qubes-core-admin__1000/README.md
- The rules behind this round: /srv/lanes/RESUBMIT-CODE-core-admin/ref/dup999-INSTRUCTIONS.md (CG1-CG7, P1-P6), written after marmarek said about our #999 "the amount of duplication" and "AI-assisted is one thing, but unfiltered LLM output is another".
- Nobody has reviewed or commented on the pull request (only the codecov bot); state fetched 14 Dec 2026 15:33 UTC: /srv/lanes/RESUBMIT-CODE-core-admin/work/live2/pr-1000-pr.json, pr-1000-issue-comments.json, pr-1000-reviews.json.

What this round decides: whether this diff and this commit message can ship as the PR's single commit. The PR text is written later by another step and is not part of this round. The code author is Claude Fable 5.2.
