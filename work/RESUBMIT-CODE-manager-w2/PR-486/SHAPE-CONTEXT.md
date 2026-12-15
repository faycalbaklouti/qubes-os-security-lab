# Context for the shape review of QubesOS/qubes-manager#486

- The tree that would ship: 41c8d2aa8478ff8dd69b3d06f559c151795dce31 (commit 5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2), one commit on top of upstream `main` 55a87fe7ae5d.
- A read-only checkout of exactly that tree is at /srv/lanes/RESUBMIT-CODE-manager-w2/trees/pr-486 on this host (a git worktree; `git -C /srv/lanes/RESUBMIT-CODE-manager-w2/trees/pr-486 diff origin/main` shows the change). Read the whole repository there, not only the diff: the helpers in `qubesmanager/utils.py`, `qubesmanager/common_threads.py`, the tests in `qubesmanager/tests/` and their fixtures in `conftest.py`. Do not edit anything there.
- The problem: QubesOS/qubes-issues#10433 (the clone dialog does not let the user edit the suggested name when the source qube name contains a dot), reported by users, open.
- CI of the repository on the merge of this commit with `main`: GitLab pipeline 3191005282, all jobs passed; checks:tests 424 passed, 1 skipped; checks:pylint 10.00/10.
- End-to-end proof on this tree (Qubes OS 4.3.2, qubes-manager 4.3.25 with and without the change): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/364fee3d6e1fb52d58f4496b9ceb4a33b5f61ff2/proofs/QubesOS__qubes-manager__issue-10433/README.md
- The author's decision and owner note: DECISION.md (artifact). The mechanical checks: style-shape.txt and style-commit-msg.txt.
- Nobody has reviewed or commented on the PR yet.
