# Lane IF1: user-reported dom0 core issues (core-admin, core-admin-client, core-admin-linux)

Status: done. Two fixes for issues users (here: the lead maintainer) reported are proven end to end and queued for the judges. Nothing was posted on GitHub, mailing lists or Matrix; the only public action is the two proof folders pushed to our own tracker ([publish.log](publish.log)).

Run: resumed 2026-12-12 23:35 UTC after the first IF1 run (OpenCode child, cut off at 22:07 UTC) had claimed #10926 and #9890, booted lab `if1` and written the code part of the #9890 fix. Everything in this session ran on anthropic/claude-opus-5-5; no step was declined or rerun on another model.

## Fixes

| Issue | Branch, commit (on upstream main 9bd168a) | Before (stock 4.3.36 RPMs) | After (4.3.36 + fix RPMs) | Proof | Queue item |
|---|---|---|---|---|---|
| QubesOS/qubes-issues#10926 qvm-remove crashes when removing two templates, while one is in use | `vm-klass-dom0` 3fbec7c ("vm: fix klass of dom0 without a cached class"); 4.3 backport 5c674d3 | t1 removed, then `AssertionError` in `QubesVM.klass` ([log](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/10926-before-stock.log)) | t1 removed, then `VM e2e-if1-t2 cannot be removed. It is in use as: - global property default_template` ([log](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/10926-after-if1klass.log)) | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/651eb7a3aaf4cdb2106832c8966100b1c9e38202/proofs/QubesOS__qubes-core-admin-client__vm-klass-dom0/README.md) | ../JUDGE-QUEUE/items/IF1-10926-pr.json |
| QubesOS/qubes-issues#9890 `qvm-pci ls -s <name>` lists assignments for other qubes too | `qvm-device-ls-s-filter` a266483 ("qvm-device: list only the selected qubes' assignments"); 4.3 backport 5141614 | `qvm-pci ls -s work`, `-s sys-net` and `qvm-block ls -s work` list other qubes' assignments ([log](proof/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/logs/9890-before-stock.log)) | those three print nothing; the diff over 13 listing commands is exactly those 3 lines ([diff](proof/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/logs/9890-before-after.diff)) | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1082bd82618f0fade3f444e80e7a03398aa070b6/proofs/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/README.md) | ../JUDGE-QUEUE/items/IF1-9890-pr.json |

Planned titles and bodies: [planned/](planned/) (`pr-10926-title.txt`, `pr-10926-body.md`, `pr-9890-title.txt`, `pr-9890-body.md`, plus both patches). Both titles end in `[bug:low]`, to be confirmed by the priority judge. Commits are unsigned, author and committer faycalbaklouti noreply, in [cac/](cac/) and [if1.bundle](if1.bundle); backport branches in [r43-backport.bundle](r43-backport.bundle).

## Evidence (all in this directory)

- Root causes. #10926: `admin.vm.List` on dom0 lists all qubes, while `klass` asserted one line. The first removal clears the qube list cache, `vm_dependencies()` creates a dom0 object through `default_guivm`, and `refresh_cache()` reads its `klass`. The one-liner `get_blind("dom0").klass` fails on stock and prints `AdminVM` with the fix ([regression before](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/10926-regression-before-stock.log), [after](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/10926-regression-after-if1klass.log)). #9890: `list_devices()` loads every qube's assignments (needed for the backend case) and never filtered them.
- Lab and versions: Qubes OS 4.3.2 nested lab on aws3 (KSM on at L0), dom0 boot_id 9bccaff0-3a90-4cdf-9acb-54751700579b, stock qubes-core-admin-client/python3-qubesadmin 4.3.36-1.fc41 with `rpm -V` clean, the newest in R4.3 current and current-testing ([repo-versions.txt](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/repo-versions.txt)); release4.3 = v4.3.36 = 57a4b6c ([source-refs.txt](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/source-refs.txt)).
- Builds: Fedora 41 container, `rpmbuild` from the spec template; 4.3.36-1.if1klass.fc41 and 4.3.36-1.if1lss.fc41, sha256 in [rpm-sha256-and-copy.log](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/rpm-sha256-and-copy.log); installs with `rpm -Uvh`, `rpm -V` clean ([install-if1klass.log](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/install-if1klass.log), [install-if1lss.log](proof/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/logs/install-if1lss.log)). Each build has only its own fix. The 4.3 cherry-pick of a266483 needed a test-file context fix ([build-logs/run.log](build-logs/run.log), [build-logs/run2.log](build-logs/run2.log)).
- Unit tests ([unit-summary.txt](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/unit-summary.txt), [build-logs/w/](build-logs/w/)): `test_021_klass_dom0` and `test_007_list_assignments_of_other_vms` fail on main with only the test added and pass on the PR heads and the 4.3 backports. Full `run-tests` (893 tests on main) gives the same 12 failures on each base and its fix branch (qvm-clone appmenus and template import tests that need tools the container lacks).
- Lint: pylint 4.2.0 as in CI, mypy 2.4.1 and black 26.12.0 report nothing new compared with main ([lint-compare.txt](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/lint-compare.txt), [lint-compare.txt](proof/QubesOS__qubes-core-admin-client__qvm-device-ls-s-filter/logs/lint-compare.txt)).
- Overlap: `git merge-tree` against the 11 open qubes-core-admin-client PRs that touch the same files gives the same result as main for each of them ([merge-tree.log](proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/merge-tree.log)).
- Duplicates: no open or merged PR linked to either issue, no comment since 2025-04-09 (#9890) or ever (#10926); ACTIONS.md and the judge queue had no entry for them on 2026-12-13 ([timelines.json](timelines.json) for the 12 Dec state).
- Claims: both issues are in ../ISSUE-FIX-CLAIMS.txt as IF1 (2026-12-12T22:07:29Z).

## Triage

[triage.md](triage.md): 100 open `affects-4.3` issues labelled `C: core` or `C: storage` ([cands.json](cands.json)), each with the timeline checked ([timelines.json](timelines.json)). 2 fixed here, 21 already being worked on (open PRs, ours or others'), 15 doable but left because of the 2-fix limit (the best next candidates are #11109 qvm-volume info timestamps, #9373 `qvm-device attach --persistent` alias, #10936 dom0 qvm-copy-to-vm error text and #11128 qvm-block frontend-dev validation), 2 probably fixed already by merged docs PRs, 60 skipped (other components, hardware, design decisions, our own issues).

## Lab

Private lab `if1` on aws3 was reused from the first run, used for all live tests, then destroyed: QEMU stopped, /srv/e2e/if1 removed, other labs untouched ([cleanup.log](cleanup.log)).

## Open (for the orchestrator's judges)

- Maintainer-view pre-review, clarity judgement and priority judgement of both PRs (lanes can't start subagents), then re-sign with C639016166787AC6 and post.
- The #9890 body's folded traces show the throwaway image path /root/completion-20261212/IF1/blk.img inside verbatim qvm-block output; keep or shorten as judged.
- Not covered by the tests: bare metal (not needed for these code paths), USB devices (none in the lab), real PCI passthrough, a management qube with restricted `admin.vm.List`, and installing the main (4.4.x) packages, which conflict with R4.3 dom0. Each is stated in the proof and the planned body.
