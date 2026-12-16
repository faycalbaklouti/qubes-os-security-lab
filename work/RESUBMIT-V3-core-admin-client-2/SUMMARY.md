# RESUBMIT-V3-core-admin-client-2: summary

Lane on Claude Opus 5.5 (writer gate: Fable 5.2 and 5.1 unavailable). All five PRs read from GITHUB-SNAPSHOT (taken 2026-12-16T04:07:35Z); no maintainer asked for a change (marmarek's only comment is "PipelineRetry" on #544), so no reply is queued. Every branch is rebuilt on main e0746d6 (the PRs' base 9bd168a fails CI pylint; main touched none of these files). No code from the earlier rework lanes w2a/w2b is reused (their transcripts are on another host).

| PR | keep or rewrite | commits | diff before -> after (against base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #543 [sec:low] | rewrite (small): finalize_tags() reuses its tag list and removes only tags present; title [bug:mid] -> [sec:low] | 2: fix, test | 2f, 15+, 1- -> 2f, 12+, 2- | test_060 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__543-rework (new bare-metal live run: stock, fix, stock again) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-543.json (pr-revision) |
| #544 [bug:low] | keep code (2 lines), new tests' assertions, new title | 3: test (passes on main), fix, test | 2f, 61+, 2- -> 2f, 65+, 2- | test_043 fail/pass/fail, test_044 pass in all; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__544-rework (links the 12 Dec bare-metal run of the identical code) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-544.json (pr-revision) |
| #545 [bug:mid] -> [bug:low] | rewrite: narrowed from 5 changes to the fix for qubes-issues#11402 | 2: fix, tests | 6f, 117+, 12- -> 2f, 70+, 2- | test_030/031 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__545-rework (new live run, 4.3.36 + #520 RPMs with and without the fix, Qubes OS 4.3.2 dom0) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-545.json (pr-revision) |
| #547 [bug:low] | keep code; fixture order changed | 2: fix, test | 2f, 15+, 4- -> 2f, 15+, 4- | test_021 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__547-rework (links the 12-13 Dec live run of the identical code) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-547.json (pr-revision) |
| #548 [bug:low] | held (code kept, split into fix + test, tree a107a71c) | 2: fix, test | 2f, 38+ -> 2f, 37+ | test_007 fail/pass/fail; test_001, test_005 pass; CI = main | none new | none: patch council blocked in round 3 (PR-548/DECISION.md) |

CI: GitLab's qubesos-ci image plus the jobs' packages (ci/Containerfile), `checks:pylint` and `checks:tests` with ENABLE_SLOW_TESTS=1 as gitlab-runner. Every commit: pylint 10.00/10. run-tests errors on every commit and on main alike: test_300_r4_no_space (TC_10 and TC_11, needs a tmpfs mount the container doesn't allow) and an intermittent test_071_validators or test_013_common_args_guid_config (Xlib connection reset under xvfb). Logs: ci/logs (final), ci/logs-superseded (earlier trees).

## Held: #548 (reason for the orchestrator)

The patch council blocked in round 3 (Gemini 4 Neon; GPT 6.3 Astra failed in that round). Blocking 1: piotrbartman's commit 922bce8 ("q-dev: fix qvm-device", Oct 2024) introduced the bug by loading all qubes' assignments in list_devices(); the critic wants the selection moved into _load_devices(). I confirmed the history; the place of the fix is a design choice on a maintainer's code. Blocking 2: test commit subject and body wording. To go on: GRANT-ROUND-4 for a revision in _load_devices(), or ask the maintainer. Branch r548 (head 7086b2f7) is in this lane's notes; no bundle is queued.

## For the orchestrator

- #545 now fixes only QubesOS/qubes-issues#11402. QubesOS/qubes-issues#11383 and #11401 name #545 as their fix in their bodies; correct those lines after the push. The dropped parts are in PR-545/TRACKER-NOTE.md. The fix needs #520 (on main); a release4.3 backport needs 31cea81 too.
- #544's earlier proof says the notification counter was 0 in both runs, while its screenshot shows the stock notification; the new proof README says so.
- Shared labs: the nested lab dom0 (boot_id bc0c5942) can't run a paranoid restore: the restore DisposableVM gets no GUI session (qubes.WaitForSession hangs). /var/run/qubes/backup-paranoid-restore.lock on that dom0 and on perf2bm/perf3bm is root:qubes 0644 from earlier root runs, so a restore as `user` fails with PermissionError.

## WARN answers (style-check)

- Commit messages: `prefix` WARN on backup:, backup/restore:, vm:, qvm-device: (all used by merged commits on the same files, e.g. 31cea81, "qvm-device: unassign a port by its stored assignment").
- PR bodies: S6 long_sentence on the one-sentence `Written with AI assistance:` line, which the rules require as one sentence.
- Shape: #545 old-tests WARN is the extended import line in the test module; #548 test-copy WARN is test_007 calling the module's own expected_device_call fixture like test_001 and test_002.

## Model record (this lane, from this transcript and the council records)

| step | model |
|---|---|
| plans, code, tests, commit messages, FACTS.md, proof READMEs, live runs, unit arms, CI | Claude Opus 5.5 |
| PR bodies | Claude Fable 5.1 via prose_writer.py (#545 also Claude Opus 5.5 as its fallback), then edits (leads, trace folds, disclosure sentence) by Claude Opus 5.5 |
| critics | GPT 6.3 Astra (plan, patch, shape, prose rounds); Gemini 4 Neon (#548 patch round 3, after GPT 6.3 Astra failed) |
| earlier steps | in each queue item's `models` field, from RESUBMIT-ATTRIB/attribution.json |

## Lab cleanup

- nested lab dom0: e2e-rv3cac2-* qubes removed, /var/tmp/rv3cac2 removed, management_dispvm back to default-mgmt-dvm, stock 4.3.36 reinstalled, rpm -V clean, SWAP.log START/END lines written. Logs kept in /root/e2e/RV3CAC2/logs.
- perf2bm (bare metal, KSM off): the #543 run took /root/e2e/LOCK only for the package swaps; e2e-rv3cac2-* qubes (incl. the template e2e-rv3cac2-tpl) removed, stock 4.3.36 reinstalled, rpm -V clean. My first run there left the global management_dispvm pointing at e2e-rv3cac2-mgmtdvm from 05:44:11Z until I reset it to its default (-D) about 3 minutes later; the cause (an empty old value was not restorable with `qubes-prefs management_dispvm ""`) is fixed in run543.sh and recorded in SWAP.log.
- Queue items: RESUBMIT-V3-core-admin-client-2-PR-543, -544, -545, -547 in JUDGE-QUEUE/items. Proof folders to publish: proof-for-publish/QubesOS__qubes-core-admin-client__{543,544,545,547}-rework (checked with git check-ignore: nothing ignored; style-check --kind issue: 0 FAIL; WARNs are D0 sentence notes on tables and identifiers).
