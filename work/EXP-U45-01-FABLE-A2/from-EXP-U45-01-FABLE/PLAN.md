# PLAN: qubes-ansible uses an existing `disp-mgmt-<target>` qube as its management DispVM

Author: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 access constrained). Upstream base: QubesOS/qubes-ansible main 81a852b. The shipped 1.4.3 has the `qubes_proxy.py` of f5ff0cd, whose `_start_mgmt_disp_vm()` is the same as main's (main only adds the RPC error handling of d8e6bb7 and formatting).

## Problem

The `qubes_proxy` strategy (the default strategy once `qubes-ansible` is installed in dom0, set by `update-ansible-default-strategy`) looks up a qube named `disp-mgmt-<target>` in `_start_mgmt_disp_vm()`. When one exists, it starts it and uses it as the management DispVM without checking what it is, grants it `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` into the target, and sends it the play with the target's variables. Its own documentation says "For each target host, a dedicated DispVM is created to run the play."

Security grounds (facts for the PR's second paragraph, worded there in QSB form): the attacker prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode` and controls each restored qube's name and private volume. The boundary crossed is from that restored qube to root in a different, existing qube that was not in the backup (the play's target). Preconditions: qubes-ansible installed in dom0 (opt-in), such a restore, then a play for that target through the proxy strategy. The before and after results are pending. The related Salt issue is QubesOS/qubes-issues#11412, fixed by the open QubesOS/qubes-mgmt-salt#50.

## Where it goes

One PR on QubesOS/qubes-ansible with one commit and `Related to QubesOS/qubes-issues#11412` (not `Fixes`: that issue is about qubesctl and closes with the Salt PR). No new issue, because the PR carries the explanation (ben, 12 Dec chat steer). Whether to add a one-line comment on #11412 that links the PR is decided in the text round (the verifier recommended it).

## Code options

A. Always create a new DispVM per run in `_start_mgmt_disp_vm()`, which owns the only lookup. The name is `disp-mgmt-` plus the first 12 characters of the target, `-` and 8 hex digits from `secrets.token_hex(4)` (`os.urandom`, so forked workers don't share state): `DISPVM_NAME_MAXLEN - len(suffix) - 1` characters of `disp-mgmt-<target>`, 31 at most. Drop the lookup, the `dispvm_mgmt_name` property and `_dispvm_initially_running`, so `finally` always kills the DispVM, and pass `dispvm.name` to `collect_result`. Same scheme as qubes-mgmt-salt#50. Today two targets that share their first 21 characters get the same name; with A they don't. User-visible consequence: a policy or script that names `disp-mgmt-<target>` explicitly no longer matches. README and CI don't, and `ansible.CreateManagementPolicies` writes the qrexec rules for each run's name.

B. Keep the fixed name and use an existing qube only if it is a DispVM with `auto_cleanup` and the expected template, otherwise refuse it (as admin-client's `clear_old_tags()` checks the restore DispVM). This also blocks the case at hand (a paranoid-mode restore creates only AppVM, StandaloneVM and TemplateVM qubes), but it keeps a reuse path whose safety depends on property checks, adds more code than A, and diverges from the Salt fix.

C. Check in dom0's `qubes-ansible-manage-policies`. Rejected: the proxy has already started the qube when the script runs, `check_tag()` returns early for dom0 callers by design, and the decision is made by the proxy's lookup.

Also rejected: `DispVM.from_appvm` (`admin.vm.CreateDisposable`). The README's and CI's management-qube policies grant `admin.vm.Create.DispVM`, and it can return an already running preloaded disposable, so `netvm` and `gui` couldn't be set before start.

Recommendation: A. Evidence: the plugin's documentation promises a dedicated DispVM; marmarek's review of the strategy (PR #15, quoted in the repository guide) asked that a forgotten setting "should not result in weaker" security, i.e. secure by default; Salt and Ansible share the `disp-mgmt-` convention (family guide), so the two fixes should match; qubesd names unnamed disposables freshly on each start. No maintainer has commented on #50 yet, so it is our pattern, not an approved one.

## Open point: a DispVM that fails to start

qubesd removes a disposable with `auto_cleanup` that fails to start since core-admin 3b2dcc1b (v4.3.55, now in current-testing). qubesd 4.3.53 (current stable, and the lab) keeps it halted. Today the next run reuses that halted `disp-mgmt-<target>`; with A it stays as `disp-mgmt-<target>-<hex>` and is never reused. Options: (i) leave removal to qubesd, which owns that state and is fixed there (smaller patch); (ii) as in #50, wrap `start()` and delete a DispVM that never started, ignoring `QubesVMNotFoundError` (about 6 more lines). Leaning (i); check the leftover on 4.3.53 in the lab and say it in one sentence.

## Test, in the repository's fixtures

`tests/qubes/test_proxy.py`, new `test_proxy_ignores_existing_qube_named_as_mgmt_dispvm(run_playbook, vm, request)`: create `disp-mgmt-<vm>` cut to `DISPVM_NAME_MAXLEN` with `run_module` and `request.node.mark_vm_created`; run a one-task debug play on `vm`; assert the play succeeds, the `QUBESOS [...]` banner names a `disp-mgmt-` qube, and it doesn't name the existing one. On main that qube runs the play (or the play fails if its template lacks `qubes.AnsibleVM`), so the test fails; with A it passes. Three arms with the branch's tests package and `qubes-ansible` from 1.4.3, main 81a852b (same tree as the branch with the commit reverted) and the branch.

## End-to-end proof

Lab: Qubes OS 4.3.2 under KVM, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36. dom0 gets the shipped qubes-ansible 1.4.3, then an RPM built from the branch with the repository's own spec; the management DispVM template gets qubes-ansible-vm 1.4.3. A backup holding an AppVM `disp-mgmt-work` that carries its own `qubes.AnsibleVM` in its private volume is restored with `qvm-backup-restore --paranoid-mode`. Then a one-task play on `work` runs once per package. Expected before: the restored qube is started and its service writes a marker file as root in `work`. Expected after: a new `disp-mgmt-work-<hex>` runs the play, the restored qube stays halted, and there is no marker. Regression: the suites that load the proxy strategy (`test_proxy.py`, `test_cli.py`, `test_legacy_cli.py`) in dom0 on main's build and the branch; a two-host play whose targets share their first 21 characters, and a 31-character target; after each run no `disp-mgmt-*` qube and no matching policy line left; the marker deleted before every run; the lint command as in CI. Failed start: two runs with a management disposable that can't start, on qubesd 4.3.53 with 1.4.3 and with the branch, then the branch on qubesd 4.3.55 from current-testing. Not tested: the strategy from a management qube.

## PR text outline

Title `proxy: always create a new management DispVM [sec:mid]` (priority for the pre-judge: P: default on the Salt twin, lowered only by qubes-ansible being opt-in). Body in D2.1 order: what breaks (no identifiers), security grounds as a QSB-style sentence, cause and fix with the name consequence and the failed-start clause, verification in one or two sentences with the proof link, one fold per run, then `Related to QubesOS/qubes-issues#11412`, `Models used:` and `Written with AI assistance.`. No comment on #11412.

## Decision (after round 1)

Option A, with the corrections above; failed start (i) unless qubesd 4.3.55 doesn't remove a disposable that fails to start; no comment on #11412. Reasons and every critic point: council/round-1/RESPONSES.md.

## Decision (after round 2, patch)

`run()` owns the DispVM's lifetime, so it also covers the setup between start and the play: the temp dir and `_add_rpc_policies()` move into the `try` (temp dir first), and `kill()` goes into a nested `finally` after policy removal and temp-dir cleanup (removal must stay first: `check_tag()` looks the DispVM up for management-qube callers). A failed start stays with qubesd as decided (option i). The lab adds one case: the policy helper fails, on main, on the round-2 build and on the final build; after it, no DispVM may be left running. Every point: council/round-2/RESPONSES.md. Commit 007cbeb6, tree 05078d1a.

## Decision (after round 3, patch)

The nested `finally` became a `contextlib.ExitStack` in `run()`: each cleanup is registered once its setup step succeeded and they run in reverse order (files, policy removal, `kill()`), so no failure skips another cleanup and none runs for a step that didn't happen; `mkdir()` is after the policy step again, as on main. A new in-process test covers the policy-setup failure. Configuration failure before `start()` stays out (rejected with reasons in council/round-3/RESPONSES.md; tracker note). Commit a8b47668, tree 556e3130.
