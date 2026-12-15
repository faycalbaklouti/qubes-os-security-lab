# Context for the shape round on QubesOS/qubes-core-admin#1036

You may read these paths on this host. Do not modify anything under them.

- The exact tree that would ship: commit a65a97bc186a4c1c73e7a699f2a1094789bd19c5, tree 39ec465fc88a3ba39425fbffecf94f978697195c, checked out at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-1036 (its parent e4f81ba1 is upstream main of 13 Dec; upstream main is now 54618967, one unrelated commit later, checked out at /srv/lanes/RESUBMIT-CODE-core-admin/work/wt-main). The artifact is `git format-patch` of that commit.
- The author's decision note with the reasons for keeping this tree: DECISION.md (in the inputs).
- Our gate's diff numbers for this tree: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/shape-before.txt
- The three unit-test arms run today on this tree: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/unit-arms/arms.txt
- The published live proof (stock, patched, stock again; must-keep-working list): /srv/lanes/RESUBMIT-CODE-core-admin/work/proofs-pub/QubesOS__qubes-core-admin__expire-on-resume/README.md
- The pull request as GitHub shows it: /srv/lanes/RESUBMIT-CODE-core-admin/work/PR-1036/live/pr.json and issue-comments.json. No person has reviewed or commented.
- The rules behind this round: /srv/lanes/RESUBMIT-CODE-core-admin/ref/dup999-INSTRUCTIONS.md (P1, P2, CG2, CG4, CG5).
- marmarek's two inline comments on our #999 (11 Dec 2026), quoted in full:
  - on qubes/firewall.py: "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`. And the fragment below duplicates it even more. I think this could be improved by `_expire_rules()` doing just that - removing expired rules from `self.rules` and return some useful information (for example if any rule was expired, or maybe time of the next expiring rule) - to be used by the caller to call save, firing an event or similar when needed."
  - on qubes/vm/mix/net.py: "This looks like excessive micro-optimization. It's okay to simply always load firewall on domain load"

Who wrote the code: Claude Fable 5.2 (lane EXP-U27-ver, 14 Dec 2026). The commit under review differs from the live PR head d3b98311 only in its message: the Co-authored-by trailer is gone.

A "shrink" verdict sends this PR back to a rewrite, which includes a new live run with about four minutes of S3 suspend per arm. Say "shrink" only for something a maintainer would ask to remove.
