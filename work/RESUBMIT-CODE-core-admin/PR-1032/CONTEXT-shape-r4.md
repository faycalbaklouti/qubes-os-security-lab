# Context for the shape round on QubesOS/qubes-core-admin#1032

You may read these paths on this host. Do not modify anything under them.

- The artifact is `git format-patch` of commit db5f38c6dc5c3299f754ad155b752bc568c07217, tree a9842ffcd18a276c3b8606cc6e85fb6a8835e157: the exact tree and message that would ship, checked out at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-1032 (one commit on upstream `main` 54618967; `main` itself is at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-main).
- The tree is the one patch round 3 judged (clean). Three sentences of the commit message changed after that round, as its RESPONSES.md says.
- The earlier rounds with the author's answers: /srv/lanes/council/RESUBMIT-CODE-core-admin-1032/ (each round's SUMMARY.md, critiques and RESPONSES.md). The plan: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/PLAN.md. The author's decision note: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/DECISION.md
- Who wrote it: Claude Fable 5.2 wrote the test and the commit message. The one changed line of `qubes/ext/admin.py` is the line the pull request's first head already had (Claude Opus 5.5); Fable kept it.
- Unit arms and the repository's CI commands on this tree: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/unit-arms-a9842ffc/arms.txt and /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/ci-a9842ffc/ (1073 passed against 1072 on `main`; the same 50 failing or erroring ids as `main`, storage and pool tests the container can't run; pylint 10.00/10; mypy clean; black unchanged).
- The live runs on the built package, with the result as a table: /srv/lanes/council/RESUBMIT-CODE-core-admin-1032/round-2/RESPONSES.md. Raw logs: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1032/live-raw/. The proof folder with its README: /srv/lanes/RESUBMIT-CODE-core-admin/work/proof-for-publish/QubesOS__qubes-core-admin__1032-r2/
- The rules behind this round: /srv/lanes/RESUBMIT-CODE-core-admin/ref/dup999-INSTRUCTIONS.md (P1, P2, CG2, CG4, CG5).
- Nobody has reviewed or commented on the pull request (only the codecov bot); state fetched 14 Dec 2026 19:03 UTC: /srv/lanes/RESUBMIT-CODE-core-admin/work/live3/pr-1032-pr.json and pr-1032-issue-comments.json.

Only remove: a `shrink` verdict sends the PR back to a rewrite.
