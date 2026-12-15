# Context for the shape round on QubesOS/qubes-core-admin#1036

You may read these paths on this host. Do not modify anything under them.

- The artifact is `git format-patch` of commit e5cb6ef3e45a7e2154f4f895efb78b4f13152a20, tree dbab1ff64554b1127b77c81dad792e62ac75a9d6: the exact tree that would ship, checked out at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-1036 (parent e4f81ba1, upstream main of 13 Dec; upstream main is now 54618967, one unrelated commit later).
- The earlier rounds of this council, with the author's answers: /srv/lanes/council/RESUBMIT-CODE-core-admin-1036/ (each round's SUMMARY.md, critiques and RESPONSES.md).
- The rules behind this round: /srv/lanes/RESUBMIT-CODE-core-admin/ref/dup999-INSTRUCTIONS.md (P1, P2, CG2, CG4, CG5).
- The live PR head is d3b98311 (tree 39ec465f); this commit changes only the new test (setup lines the round-1 critics would remove, an explicit `expire` value, a comment) and the commit message. `qubes/api/internal.py` is byte-identical to the live head and to the tree of the published live proof: /srv/lanes/RESUBMIT-CODE-core-admin/work/proofs-pub/QubesOS__qubes-core-admin__expire-on-resume/README.md
- Unit arms and full CI on this commit: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/unit-arms/arms.txt and /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/ci-head/ (same 50 failing ids as main, which are storage and pool tests the container can't run).
- The author's decision note: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/DECISION.md

Who wrote the code: see the RESPONSES.md files (Claude Fable 5.2; any later lines by Claude Opus 5.5 are named there). Only remove: a `shrink` verdict sends the PR back to a rewrite.
