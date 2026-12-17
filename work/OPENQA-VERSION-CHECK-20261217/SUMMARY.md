# OPENQA-VERSION-CHECK-20261217: summary

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-maintainer-review qubes-submission-council 2026-12-17T14:40Z (no compaction in this session)
guide read: openqa-tests-qubesos 2026-12-17T14:41Z (main b80457c)

## Ready

- PR for marmarek's request (priority maintainer): one commit on QubesOS/openqa-tests-qubesos main b80457c, head 451a4474506a0f26f95cd8b3d62c48725bf54320, tree 9cdb0035012e1b9f26af5af7583493e7f7fed0df, 3 files changed, 70 insertions. Bundle verified against a fresh upstream clone.
- Title "Add a job checking component versions across qubes [feat:mid]" (tag proposed; the priority judge decides), body planned/pr-body.md (the prose council's cut text, byte for byte), proof folder proof-for-publish/QubesOS__openqa-tests-qubesos__package-versions-check/ (README written by Claude Opus 5.5), Matrix note texts/matrix-note-marmarek.md.
- Queue item JUDGE-QUEUE/items/OPENQA-VERSION-CHECK-20261217-pr.json with "priority": "maintainer".
- Not a draft: the openQA module itself ran, chained after a parent, on a private openQA instance.

## Open: one shape review (needs the orchestrator)

Council item OPENQA-VERSION-CHECK-20261217-pr used all three rounds: plan (2 blocking points, answered), patch (2 blocking, fixed), shape on tree 8949581 (verdict shrink: delete "only" in the commit message, and narrow "if the list of a qube is missing" to "if the parent reports a failed or empty package list" in README and commit message). Both were applied exactly as worded; the module and main.pm are byte-identical to the reviewed and tested tree. Because every change needs its review by another family and council.py stops at round 3, the item needs a GRANT-ROUND-4 file in /srv/lanes/council/OPENQA-VERSION-CHECK-20261217-pr/ and one shape round on tree 9cdb003 (context: round-3/RESPONSES.md and shape-context.md). Command: `cd /srv/lanes/OPENQA-VERSION-CHECK-20261217/lane && python3 /srv/lanes/council.py --item OPENQA-VERSION-CHECK-20261217-pr --round 4 --kind shape --repo QubesOS/openqa-tests-qubesos --author anthropic/claude-opus-5-5 --context shape-context.md final.diff commit-message-final.txt style-shape.txt` (final.diff, commit-message-final.txt and style-shape.txt are for tree 9cdb003).

## Findings that differ from the brief

1. The 10 Dec run is not a negative control. core-admin-client has been 4.3.36 in dom0 and fedora-44-xfce but 4.3.35 in debian-13-xfce, whonix-gateway-18 and whonix-workstation-18 since the 19 Nov build (job 205442); jobs 206367, 207519, 208440 (10 Dec) and 209510 (17 Dec) have the same skew. The last clean update run is the 12 Nov build, job 204519, used as the clean control. (The restore-in-dispvm tests still passed on 10 Dec, job 208491, so the skew became visible as a test failure only on 17 Dec.)
2. The reporting script's comparison (utils/lib/openqa_api.py, get_update_issues with PackageName and utils/github_package_mapping.json) flags linux-kernel and vmm-xen on all 35 kept lists: fedora-44-xfce has Fedora's kernel 7.x and xen-libs 4.21, dom0 has kernel 6.18 and xen-libs 4.19.6, and on hw13 dom0 also has kernel-latest. So its warning is always there, which explains "nobody reads". The new check skips kernel and xen-libs outside dom0 and compares per-qube version sets per component.
3. sut_packages.txt is written by upload_packages_versions (lib/installedtest.pm) in update2.pm, uploaded by the worker, and copied into every chained child by fetch_packages_list.pm; the new job reuses that fetch, as marmarek suggested.

## The change

- tests/check_packages_versions.pm (new, basetest, no SUT access): rpm and dpkg lines of packages in utils/github_package_mapping.json, versions without the release as PackageName does, per-qube sets per component, kernel and xen-libs skipped outside dom0; fails with a record_info list and die; also fails on `<qube>: failed` or `<qube>: ` lines and when no component is in two qubes.
- main.pm: `elsif (get_var('CHECK_PACKAGES_VERSIONS'))` next to TEST_AEM, loading fetch_packages_list.pm and the new module instead of startup.
- README: the variable.
- No unit-test commit: the repository has no tests (marmarek on PR #36); verification is openQA runs and scratch harnesses in the proof folder. Not touched: templates.json, github_reporting.py, openqa_api.py.

## Verification

| Tier | What | Result |
|---|---|---|
| openQA, real module, chained parent | private openQA 5.1797311333 / os-autoinst 5.1797266970 (openSUSE single-instance container on aws2, two workers, no KVM), run 5 on tree 8949581 (module and main.pm identical to the final tree) | job 209510's list: failed with the core-admin-client block (job 70 qemu, job 65 null); job 204519's list: passed (jobs 71 qemu, 67 null); 6 synthetic lists fail with their messages (jobs 74-84); base b80457c and revert 32ee73e on job 209510's list: no comparison scheduled, startup until the 300 s cap (jobs 85, 87) |
| Module replay (real file, two testapi calls stubbed) | 35 lists still on openqa.qubes-os.org (29 64bit runs 20 Aug - 17 Dec, hw1/hw7/hw13 of 10 and 17 Dec) | 24 passed (up to 12 Nov), 11 failed on core-admin-client only |
| Schedule harness (real os-autoinst autotest) | 73 test suites of templates.json, variable unset | identical schedules on main and the branch |
| Not run | the job on openqa.qubes-os.org with its job group, workers and disk asset; R4.2 lists (none kept) | the maintainer adds the test suite in the web UI |

Under BACKEND=null a failing check shows as a canceled module in a failed job (os-autoinst reads the missing serial0 afterwards); with the qemu backend the module is "failed". README therefore suggests no backend.

Private-instance setup problems (runs 1-4: needles dir, OPENQA_URL without scheme, a broken web UI restart, previous commit version) are described on the proof page; only run 5 is used.

## Council record

- OPENQA-VERSION-CHECK-20261217-pr: round 1 plan (GPT 6.3 Astra, 3 blocking, answered), round 2 patch (GPT 6.3 Astra, 2 blocking, fixed), round 3 shape (GPT 6.3 Astra, shrink, 2 wording points, applied); round 4 pending a grant (above).
- OPENQA-VERSION-CHECK-20261217-prtext: round 1 prose (GPT 6.3 Astra cut and reader, clean, 0 open reader points). The --question about the tag was not answered by the cut/reader passes, so [feat:mid] stays a proposal.
- RESPONSES.md for every round are next to each round's SUMMARY.md (aws2 /srv/lanes/council/... and copied to the lab host's COUNCIL/).

## Style checks and WARN answers

- commit message: 0 failures, 0 warnings. shape (tree 9cdb003): 0 failures, 0 warnings.
- PR body: 0 failures, 1 WARN W12 (two possessives in "The job reads the parent's sut_packages.txt and uses the reporting script's component mapping ..."): the sentence comes from the council's cut; editing it after the clean round would need another review, so it stays. A judge can change it to "uses the component mapping of the reporting script" with a review.
- proof README (--kind issue): 0 failures, 1 WARN models-line: expected, this is the proof page where the per-step model list belongs.
- Matrix note (--kind comment): the disclosure FAIL applies to GitHub comments only; Matrix posts carry the bot's [agent] prefix. No D0 warnings, 30 words.

## Duplicate search

17 Dec 14:40Z: tracker docs/submissions.md (our only open PR on the repo is #70, security), JUDGE-QUEUE items/held/done/claimed, GitHub search on QubesOS/openqa-tests-qubesos (last 30 PRs, "version", open "packages") and org-wide "sut_packages": nothing covers this check. Pacing doesn't block it (#70 is a security PR).

## Models (from this lane's transcript and the council records)

| Step | Model |
|---|---|
| Duplicate search, investigation, data download and analysis | Claude Opus 5.5 |
| Plan, code, commit message | Claude Opus 5.5 |
| Plan, patch and shape reviews | GPT 6.3 Astra (council rounds 1-3) |
| Private openQA runs, replay and schedule harnesses | Claude Opus 5.5 |
| PR text, proof README, Matrix note | Claude Opus 5.5 |
| Prose cut and reader test | GPT 6.3 Astra |

The lane transcript has only claude-opus-5-5 assistant messages (566 in this session, 21 in attempt 1); no refusal fallback answered.

## Files (lab host, this lane dir)

PLAN.md, PLAN-text.md, planned/ (title, body, bundle), queue/ (copy of the queue item), checks/ (style-check outputs), texts/matrix-note-marmarek.md, proof-for-publish/QubesOS__openqa-tests-qubesos__package-versions-check/, council-context-round2.md, shape-context.md, final.diff, commit-message-final.txt, commit-msg.txt, shape-tree.txt, style-shape.txt.

## Cleanup

The private openQA container is removed. Scratch on aws2 stays under /srv/lanes/OPENQA-VERSION-CHECK-20261217/ (checkout with its worktrees, downloaded lists).

STATUS: blocked: council cap reached for OPENQA-VERSION-CHECK-20261217-pr; the round-3 shape review asked for two wording cuts, applied verbatim in tree 9cdb003; needs GRANT-ROUND-4 for one shape round on that tree. The PR, the proof, the clean PR-text council, the bundle, the queue item with priority maintainer and the Matrix note are ready.
