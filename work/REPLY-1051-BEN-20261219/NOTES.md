# REPLY-1051-BEN-20261219 notes

skills loaded: qubes-submission-council qubes-description-quality clear-human-communication qubes-code-quality 2026-12-19T04:27Z
(qubes-maintainer-review not loaded: this lane posts nothing; the judge posts.)

## State check (04:26-04:28 UTC, anonymous API)
- Comments on #1051: codecov 2026-12-18T14:07:49Z, ben-grande 2026-12-19T04:23:14Z (issuecomment-7860767830). Nothing after it.
- Reviews: ben-grande APPROVED 2026-12-19T04:13:44Z ("Changes seems correct. I'd batch the optimization calls to an openqa run nonetheless.").
- PR open, head 2acbbdfb866d2ec8d322100217bc3f74f3ddf635. Commits 3f7f0e41, c2af9d2d, 2acbbdfb (committed 13:51:38 UTC 18 Dec);
  head tree cd15dcee21f5 = TREE.txt of the proof page (94482949 head, tree cd15dcee21f5c88c4714e8beb0e838685f9c7f4d).
  So the PR head is the same tree as the commit the sk2 package was built from; the commits were re-signed only.
- No other reply for #1051 in JUDGE-QUEUE items (grep 1051: only unrelated items and REV-1046-BEN-20261218-reply).

## Facts checked
- Proof page at tracker 7c3e0fffd, README "How it was tested" (Behaviour paragraph): "The package of the restart runs was built
  before one unused import was removed from the change. A package of the final head passed the same checks afterwards, with
  10 restarts at 2478 ms (2460-2538)." Files list: results/lab/ab-sk2/ "the package of the final head".
- results/lab/ab-sk2/ab.log: pqmsk2 rpm sha256 71dc7b86..., 10 restarts, total median 2477.7 ms, min 2460.5, max 2538.1.
- PERF-QUBESD-START-MORE NOTES.md: pqmsk 074476df ("non-test code differs from the final head only by the qubesvm import"),
  pqm1046sk e1ac4926, pqmsk2 94482949 (final).
- Own check, pkgdiff.txt (RPMs extracted from the lane's bench/ folder, sha256 equal to ab.log lines):
  sk vs sk2, non-test code: only "import qubes.vm.adminvm" in qubes/vm/qubesvm.py (tests/api_admin.py also differs).
  pr1046sk vs sk2, non-test code: the #1046 changes in app.py plus that same import. So pr1046sk = main + #1046 + this PR as in sk.
- Restart table in the PR body (ben quoted it): stock 2901, sk 2508 (2344-2772), pr1046 2414, pr1046sk 2295, sk2 10 runs 2478 (2460-2538).
