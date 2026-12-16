Shape round context, QubesOS/qubes-core-admin#1017. Final tree f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415 (head 7088c12a, fix 787840e7) on main 54618967. Written by Claude Fable 5.2 (lane RESUBMIT-CODE-core-admin-w2b); split into two commits by Claude Opus 5.5.
Owner: QubesAdminAPI._get_template_feature_options(), the only place that splits the argument of CheckWithTemplate and CheckWithTemplateAndAdminVM. Reuse: self.enforce(), as vm_shutdown does for its options.
Duplication: untrusted_options == "deferred": 1 place on base, 1 on head.
git diff --shortstat vs base: PR on GitHub 2 files +35 -2; this branch 2 files +25 -2.
Tests (CI commands, Fedora 41 container, 16 Dec): test_313 fails on base (1 failed), passes with fix (300 passed), fails with fix reverted, passes merged into main fb2b66d8. Full suite: same failing ids on base and both commits; black, pylint, mypy exit 0 on both commits.
style-check --kind shape: 0 failures, 0 warnings.