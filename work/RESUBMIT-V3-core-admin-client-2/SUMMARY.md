# RESUBMIT-V3-core-admin-client-2: summary

Lane on Claude Opus 5.5 (writer gate: Fable 5.2 and 5.1 unavailable). All five PRs read from GITHUB-SNAPSHOT (taken 2026-12-16T04:07:35Z); no maintainer asked for a change (marmarek's only comment is "PipelineRetry" on #544), so no reply is queued. Every branch is rebuilt on main e0746d6 (the PRs' base 9bd168a fails CI pylint; main touched none of these files). No code from the earlier rework lanes w2a/w2b is reused (their transcripts are on another host).

| PR | keep or rewrite | commits | diff before -> after (against base) | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #543 [sec:low] | rewrite (small): finalize_tags() reuses its tag list and removes only tags present; title [bug:mid] -> [sec:low] | 2: fix, test | 2f, 15+, 1- -> 2f, 12+, 2- | test_060 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__543-rework (new bare-metal live run: stock, fix, stock again) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-543.json (pr-revision) |
| #544 [bug:low] | keep code (2 lines), new tests' assertions, new title | 3: test (passes on main), fix, test | 2f, 61+, 2- -> 2f, 65+, 2- | test_043 fail/pass/fail, test_044 pass in all; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__544-rework (links the 12 Dec bare-metal run of the identical code) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-544.json (pr-revision) |
| #545 [bug:mid] -> [bug:low] | rewrite: narrowed from 5 changes to the fix for qubes-issues#11402 | 2: fix, tests | 6f, 117+, 12- -> 2f, 70+, 2- | test_030/031 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__545-rework (new live run, 4.3.36 + #520 RPMs with and without the fix, Qubes OS 4.3.2 dom0) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-545.json (pr-revision) |
| #547 [bug:low] | keep code; fixture order changed | 2: fix, test | 2f, 15+, 4- -> 2f, 15+, 4- | test_021 fail/pass/fail; CI per commit = main | proof-for-publish/QubesOS__qubes-core-admin-client__547-rework (links the 12-13 Dec live run of the identical code) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-547.json (pr-revision) |
| #548 [bug:low] | rewrite (round 4, GRANT-ROUND-4): selection moved into _load_devices(), the owner of the loaded assignments; test commit reworded | 2: fix, test | 2f, 38+ -> 2f, 42+, 7- (round 3: 37+) | test_007 fail/pass/fail over the whole qvm_device module (42 tests); CI per commit = main (test commit also had the flaky test_013, 3/3 reruns pass) | proof-for-publish/QubesOS__qubes-core-admin-client__548-rework (new live run: 4.3.36 backport RPMs, stock, fix, stock) | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-core-admin-client-2-PR-548.json (pr-revision; shape round 4 ship on tree dfe11166) |

CI: GitLab's qubesos-ci image plus the jobs' packages (ci/Containerfile), `checks:pylint` and `checks:tests` with ENABLE_SLOW_TESTS=1 as gitlab-runner. Every commit: pylint 10.00/10. run-tests errors on every commit and on main alike: test_300_r4_no_space (TC_10 and TC_11, needs a tmpfs mount the container doesn't allow) and an intermittent test_071_validators or test_013_common_args_guid_config (Xlib connection reset under xvfb). Logs: ci/logs (final), ci/logs-superseded (earlier trees).

## #548 round 4 (resumed 16 Dec ~07:20Z)

The orchestrator granted one round. The selection moved into _load_devices(). list_devices() passes the selected qubes again, as it did before 922bce8. The loader reads every qube's assignments and keeps those held by, or backed by, a selected qube. The second loader call and the dict filter of round 3 are gone. Callers checked: only _load_lines() calls _load_devices(), and only list_devices() calls _load_lines(). Present devices and listings without a selection are unchanged (details in PR-548/FACTS.md). Shape round 4 (GPT 6.3 Astra): ship, no blocking point. Its one optional cut (`ass.backend_domain`, same value) is not applied because it would change the reviewed tree. Prose round 2: clean, body taken as cut. Old head 7086b2f7 is kept as branch r548-r3 in the aws2 work clone.

## For the orchestrator

- #545 now fixes only QubesOS/qubes-issues#11402. QubesOS/qubes-issues#11383 and #11401 name #545 as their fix in their bodies; correct those lines after the push. The dropped parts are in PR-545/TRACKER-NOTE.md. The fix needs #520 (on main); a release4.3 backport needs 31cea81 too.
- #544's earlier proof says the notification counter was 0 in both runs, while its screenshot shows the stock notification; the new proof README says so.
- Shared labs: the nested lab dom0 (boot_id bc0c5942) can't run a paranoid restore: the restore DisposableVM gets no GUI session (qubes.WaitForSession hangs). /var/run/qubes/backup-paranoid-restore.lock on that dom0 and on perf2bm/perf3bm is root:qubes 0644 from earlier root runs, so a restore as `user` fails with PermissionError.

## WARN answers (style-check)

- Commit messages: `prefix` WARN on backup:, backup/restore:, vm:, qvm-device: (all used by merged commits on the same files, e.g. 31cea81, "qvm-device: unassign a port by its stored assignment").
- PR bodies: S6 long_sentence on the one-sentence `Written with AI assistance:` line, which the rules require as one sentence.
- Shape: #545 old-tests WARN is the extended import line in the test module; #548 test-copy WARN is test_007 calling the module's own expected_device_call fixture like test_001 and test_002.
- #548 body: `lead` WARN (the first sentence names the command): the command is the symptom the user reported. #548 proof README: two W11 identifier WARNs on the lines that must name the RPM version and the CI setting.

## Model record (this lane, from this transcript and the council records)

| step | model |
|---|---|
| plans, code, tests, commit messages, FACTS.md, proof READMEs, live runs, unit arms, CI | Claude Opus 5.5 |
| PR bodies | Claude Fable 5.1 via prose_writer.py (#545 and the #548 round-4 body: Claude Opus 5.5 as its fallback), then edits (leads, trace folds, disclosure sentence) by Claude Opus 5.5 |
| critics | GPT 6.3 Astra (plan, patch, shape, prose rounds, including #548 shape round 4 and prose round 2); Gemini 4 Neon (#548 patch round 3, after GPT 6.3 Astra failed) |
| earlier steps | in each queue item's `models` field, from RESUBMIT-ATTRIB/attribution.json |

## Lab cleanup

- nested lab dom0: e2e-rv3cac2-* qubes removed, /var/tmp/rv3cac2 removed, management_dispvm back to default-mgmt-dvm, stock 4.3.36 reinstalled, rpm -V clean, SWAP.log START/END lines written. Logs kept in /root/e2e/RV3CAC2/logs.
- perf2bm (bare metal, KSM off): the #543 run took /root/e2e/LOCK only for the package swaps; e2e-rv3cac2-* qubes (incl. the template e2e-rv3cac2-tpl) removed, stock 4.3.36 reinstalled, rpm -V clean. My first run there left the global management_dispvm pointing at e2e-rv3cac2-mgmtdvm from 05:44:11Z until I reset it to its default (-D) about 3 minutes later; the cause (an empty old value was not restorable with `qubes-prefs management_dispvm ""`) is fixed in run543.sh and recorded in SWAP.log.
- #548 live run (shared nested lab dom0, 07:29-07:33Z): halted qubes e2e-rv3cac2-sel/-pci/-blk, loop8 and /var/tmp/rv3cac2-548 removed, stock 4.3.36 reinstalled, rpm -V clean, SWAP.log START/END written.
- Queue items: RESUBMIT-V3-core-admin-client-2-PR-543, -544, -545, -547, -548 in JUDGE-QUEUE/items. Proof folders to publish: proof-for-publish/QubesOS__qubes-core-admin-client__{543,544,545,547,548}-rework (checked with git check-ignore: nothing ignored; style-check --kind issue: 0 FAIL; WARNs are D0 sentence notes on tables and identifiers).


## Pre-judge holds of 16 Dec answered (08:07Z)

The pre-judges held #543, #544 and #545 because their proof pages opened with a commit list without hashes, followed by the shell error line `/bin/sh: 1: %h: not found`. #547's page had the same fault, so it was fixed too. In each proof-for-publish README the list now shows the short hash and subject of each final commit, read from the work clone (`git log --reverse --format='%h %s' e0746d6..<head_commit>`; trees equal the items' `tree_hash`), and the stray line is gone. Nothing else changed in those pages, and the bodies, titles, bundles, trees and models were not touched. Style-check `--kind issue` gives 0 FAIL on all four pages, and their WARNs are the same as on the pages already judged. No plan round was run, because the edit restores dropped data and changes no wording. Items 543, 544, 545 and 547 carry a note asking the publisher to republish the folders and models_step.py to repoint the proof links. Model for this step: Claude Opus 5.5 (this session).
