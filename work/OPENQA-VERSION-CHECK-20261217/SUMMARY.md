# OPENQA-VERSION-CHECK-20261217: summary

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-maintainer-review qubes-submission-council 2026-12-17T14:40Z (first session, no compaction)
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-17T18:20Z (resume for the record fixes, no compaction)
guide read: openqa-tests-qubesos 2026-12-17T14:41Z (main b80457c)

## State

- PR for marmarek's request (priority maintainer): one commit on QubesOS/openqa-tests-qubesos main b80457c, head 451a4474506a0f26f95cd8b3d62c48725bf54320, tree 9cdb0035012e1b9f26af5af7583493e7f7fed0df, 3 files changed, 70 insertions. Bundle verified against a fresh upstream clone. The resume changed none of it.
- Title "Add a job checking component versions across qubes [feat:mid]". Body planned/pr-body.md: the prose council's cut text byte for byte (sha256 f6c6a865bc748caf36ad18faaca4715083fc0ae3dd627cfd4e308882c009a38b), with PROOF_URL where the proof link goes.
- Proof folder proof-for-publish/QubesOS__openqa-tests-qubesos__package-versions-check/ (README by Claude Opus 5.5, sha256 e958ae65a306e33c79f914f5a9548826f1bc82dae2871b220a543b06e6b21f5e). The item's "proof" points at it again, so it gets published again with the corrected model table.
- Matrix note texts/matrix-note-marmarek.md, with PR_NUMBER for the orchestrator to fill in when it posts the note.
- Queue item JUDGE-QUEUE/items/OPENQA-VERSION-CHECK-20261217-pr.json (sha256 6a3667bfca2652d7f6d1237ee47d5914227d056c9546881097d37dbead0b4e7a, "priority": "maintainer"), still held by JUDGE-QUEUE/held/OPENQA-VERSION-CHECK-20261217-pr.md (untouched, sha256 3761c6e732998da790278aeb977939839268ab193891c7da181274bac84e331b). The orchestrator lifts the hold. The item then needs a fresh judgment, because the hold verdict of 16:00:18Z predates round 4.
- Not a draft: the openQA module itself ran, chained after a parent, on a private openQA instance.

## Council: complete, last rounds clean

| Item | Round | Kind | Critic (actual model) | Result |
|---|---|---|---|---|
| OPENQA-VERSION-CHECK-20261217-pr | 1 | plan | GPT 6.3 Astra (gpt-6.3-astra) | blocking, 3 points, answered |
| | 2 | patch | GPT 6.3 Astra (gpt-6.3-astra) | blocking, 2 points, fixed |
| | 3 | shape, tree 8949581 | GPT 6.3 Astra (gpt-6.3-astra) | shrink: delete "only" in the commit message, narrow "if the list of a qube is missing" to "if the parent reports a failed or empty package list" in README and commit message; both applied verbatim |
| | 4 | shape, tree 9cdb003, under GRANT-ROUND-4 | GPT 6.3 Astra (gpt-6.3-astra) | ship, RESULT clean, 0 points |
| OPENQA-VERSION-CHECK-20261217-prtext | 1 | prose: cut and reader passes on title and body | GPT 6.3 Astra (configured critic; council.py records no actual model for prose passes) | clean, 0 open reader points |

Round 4's RESPONSES.md (sha256 c93bf223bd1e10f747fbd1e2fdcdbe9a98578ef3155838adb1c43eabfff0f80e) and TREE.txt were written at 16:13Z by a separate Claude Opus 5.5 record-keeping session. RESPONSES.md answers every point with no change, and TREE.txt records tree 9cdb0035012e1b9f26af5af7583493e7f7fed0df. RESPONSES.md for every round sit next to each round's SUMMARY.md (aws2 /srv/lanes/council/..., copied to the lab host's COUNCIL/). The --question about the tag wasn't answered by the prose passes; the decisions below settle it.

## Orchestrator decisions

ORCHESTRATOR-DECISIONS.md (18:16Z) records three decisions. Round 4 was granted and came back clean. The title keeps [feat:mid]: the second-family priority judge, Gemini 4 Neon, rated it feat:low with feat:mid as its only alternative when recurring release-QA impact is weighted, and that weight applies because the skew keeps coming back. This non-security PR goes out during the stop on non-security submissions because the project lead asked for it, and #70, our other open PR in the repository, is a security fix.

## Record fixes in the 18:18Z resume (Claude Opus 5.5)

1. Proof page: the Models section is now the marked per-step table other proof pages use (`<!-- models: QubesOS/openqa-tests-qubesos -->`), inside a fold, since the checker's model-name rule skips folds. It adds the prose round (cuts and reader test by GPT 6.3 Astra), the round-4 review of the final tree 9cdb003 (GPT 6.3 Astra) and the kind and priority judgement (Gemini 4 Neon). One sentence in "The change" still called round 3 "the last review"; it now says "the review of the tested tree". Nothing else on the page changed.
2. PR body: the copy on the lab host had the ac832cf permalink that the publisher filled in. It has PROOF_URL again and is byte-identical to cut-pr-body.md. I checked the closing disclosure sentence against the new table and didn't change it: it names Claude Opus 5.5 as the writer of the code, the text and the tests, and GPT 6.3 Astra as the reviewer of the plan, the patch and the text. Both shape reviews are reviews of the patch, and the priority judgement is neither writing nor review, so the sentence agrees with the table.
3. Queue item, updated in place by compare-and-swap on its sha256 (e92c800a...): "proof" is the proof-for-publish folder again; "proof_published_from" and "proof_placeholders_replaced" are gone, since they described the ac832cf publish; "models" has one key per step, the same ten steps as the page's table, with their sources in "models_source" and the steps outside the PR (Matrix note, round-4 record, first pre-judge, tag decision, this resume) in "models_other_steps"; council.code lists round 4 and code_open is "none"; style_check has the new README and Matrix note results; "decisions" points at ORCHESTRATOR-DECISIONS.md; the notes describe the tag decision, the complete council and the kept hold. The file mode stays 664, and the lane's queue copies on both hosts match it.
4. Matrix note: "as core-admin-client did since 19 Nov" mixed the past tense with "since". It now reads "QubesOS/openqa-tests-qubesos#PR_NUMBER adds the package version check: the job fails when dom0 and the templates have different versions of a component, as with core-admin-client since the 19 Nov build." Of the three wordings I checked, it was the only one without a D0 finding.
5. Not changed: code, commit, bundle, tree, title, body text, the hold file.

For the orchestrator: proof_step.py skips an item while held/<id>.md, done/<id>.md, claimed/<id> or prejudge/<id> exists. JUDGE-QUEUE/prejudge/OPENQA-VERSION-CHECK-20261217-pr/ is an empty directory from 15:57, so it blocks the new publish just like the hold. proof_step.py also needs this lane's STATUS to start with done, which it now does.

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

## Style checks and WARN answers

- commit message: 0 failures, 0 warnings. shape (tree 9cdb003): 0 failures, 0 warnings. Its size line counts 0 changed non-test code lines because the heuristic doesn't count .pm files; `git diff --numstat b80457c 451a447` shows tests/check_packages_versions.pm 66, main.pm 3 and README 1.
- Size (code skill C3.1): 70 added lines, for a new job rather than a bug fix. The module holds the parsing, the mapping lookup, the per-qube comparison and the failure messages; main.pm adds a 3-line schedule branch and README one line. The round-4 review found nothing to delete.
- PR body (checks/style-pr-body.txt, checked again in the resume with the same result): 0 failures, 1 WARN W12 (two possessives in "The job reads the parent's sut_packages.txt and uses the reporting script's component mapping ..."). The sentence comes from the council's cut; editing it after the clean round would need another review, so it stays. A judge can change it to "uses the component mapping of the reporting script" with a review.
- proof README (checks/style-proof-readme.txt, --kind issue --repo faycalbaklouti/qubes-os-security-lab): 0 failures, 0 warnings; the earlier models-line WARN went away with the "Models used:" line. Five [low] INFO prompts are in unchanged sentences: W7 "It" on lines 19 and 27 and S3 "stays scheduled" on line 20. Each "It" refers to the subject of the sentence before (the test module, the shutdown module, the parent job).
- Matrix note (checks/style-matrix-note.txt, --kind comment, with and without --all-linguistics): 0 warnings, 30 words. The one FAIL is the GitHub comment disclosure rule, which Matrix notes don't use: matrix_bot.py starts every post with [agent]. The tool links QubesOS/openqa-tests-qubesos#N once PR_NUMBER is replaced by the number.

## Duplicate search

17 Dec 14:40Z: tracker docs/submissions.md (our only open PR on the repo is #70, security), JUDGE-QUEUE items/held/done/claimed, GitHub search on QubesOS/openqa-tests-qubesos (last 30 PRs, "version", open "packages") and org-wide "sut_packages": nothing covers this check. Pacing doesn't block it (#70 is a security PR).

## Models (from this lane's transcripts, the council records and the decision record)

| Step | Model | Source |
|---|---|---|
| duplicate search, investigation, data download and analysis | Claude Opus 5.5 | lane transcripts |
| plans (PLAN.md, PLAN-text.md), code, commit message | Claude Opus 5.5 | lane transcripts |
| private openQA runs, module replay, schedule harness | Claude Opus 5.5 | lane transcripts |
| review of the plan, round 1 | GPT 6.3 Astra, actual gpt-6.3-astra | COUNCIL/OPENQA-VERSION-CHECK-20261217-pr/round-1/SUMMARY.md |
| review of the patch, round 2 | GPT 6.3 Astra, actual gpt-6.3-astra | round-2/SUMMARY.md |
| shape review of the tested tree 8949581, round 3 | GPT 6.3 Astra, actual gpt-6.3-astra | round-3/SUMMARY.md |
| shape review of the final tree 9cdb003, round 4 | GPT 6.3 Astra, actual gpt-6.3-astra | round-4/SUMMARY.md |
| round-4 RESPONSES.md and TREE.txt | Claude Opus 5.5, separate record-keeping session | round-4/RESPONSES.md |
| PR text and title | Claude Opus 5.5 | lane transcripts |
| prose cuts and reader test | GPT 6.3 Astra (configured critic; no actual-model field for prose passes) | COUNCIL/OPENQA-VERSION-CHECK-20261217-prtext/round-1/SUMMARY.md |
| proof README | Claude Opus 5.5 (first session; corrected in the resume) | lane transcripts |
| Matrix note | Claude Opus 5.5 (first session; reworded in the resume) | lane transcripts |
| first pre-judge verdict (hold, 16:00:18Z) | Claude Opus 5.5 | verdicts/OPENQA-VERSION-CHECK-20261217-pr.json, judge_model |
| kind and priority judgement | Gemini 4 Neon (feat:low, with feat:mid as the only alternative); [feat:mid] proposed by Claude Opus 5.5 and kept by the orchestrator, whose model isn't in this lane's records | ORCHESTRATOR-DECISIONS.md |
| record fixes of the resume | Claude Opus 5.5 | this resume's out.jsonl |

Transcripts on aws2: attempt-1/out.jsonl has 7 assistant messages, attempt-2/out.jsonl (the first session) 212, and out.jsonl (this resume) 39 at 18:46Z. All of them are anthropic/claude-opus-5-5, and no refusal fallback answered. The counts of 21 and 636 in the first verdict counted the start, end and turn events of each message.

## Files (lab host, this lane dir)

ORCHESTRATOR-DECISIONS.md (the orchestrator's), PLAN.md, PLAN-text.md, planned/ (title, body, bundle), queue/ (copy of the queue item), checks/ (style-check outputs), texts/matrix-note-marmarek.md, proof-for-publish/QubesOS__openqa-tests-qubesos__package-versions-check/, council-context-round2.md, shape-context.md, final.diff, commit-message-final.txt, commit-msg.txt, shape-tree.txt, style-shape.txt.

## Cleanup

The private openQA container is removed. Scratch on aws2 stays under /srv/lanes/OPENQA-VERSION-CHECK-20261217/ (checkout with its worktrees, downloaded lists).

STATUS: done: round 4 on tree 9cdb003 is clean (ship), the decisions are recorded, the proof page lists the model of every step, and the queue item is updated in place with its hold kept.
