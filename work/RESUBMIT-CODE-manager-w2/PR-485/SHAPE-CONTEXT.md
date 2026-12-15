# Context for the shape review of QubesOS/qubes-manager#485

- The tree that would ship: 8c730e3f8af4bee4dfa0c0834a099cf25fc90270 (commit 1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c), one commit on top of upstream `main` 55a87fe7ae5d.
- A read-only checkout of exactly that tree is at /srv/lanes/RESUBMIT-CODE-manager-w2/trees/pr-485 on this host (a git worktree; `git -C /srv/lanes/RESUBMIT-CODE-manager-w2/trees/pr-485 diff origin/main` shows the change). Read the whole repository there, not only the diff: the helpers in `qubesmanager/utils.py`, `qubesmanager/common_threads.py`, the tests in `qubesmanager/tests/` and their fixtures in `conftest.py`. Do not edit anything there.
- The problem: QubesOS/qubes-issues#10996 (Qube Manager aborts with "ValueError: list.remove(x): x not in list" when a second qube operation finishes while the error message of a first one is open), reported by users, open.
- CI of the repository on the merge of this commit with `main`: GitLab pipeline 3191005185, all jobs passed; checks:tests 424 passed, 1 skipped; checks:pylint 10.00/10.
- End-to-end proof on this tree (Qubes OS 4.3.2, qubes-manager 4.3.25 with and without the change): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc1506dfa32a3022668034cbbebe7fe867d9a022/proofs/QubesOS__qubes-manager__issue-10996/README.md
- The author's decision and owner note: DECISION.md (artifact). The mechanical checks: style-shape.txt and style-commit-msg.txt.
- Nobody has reviewed or commented on the PR yet.
