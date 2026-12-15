# Fact list for the PR text (D1.1), with placement

Placement: V visible, T bold Testing and verification spoiler, F plain trace folds, P proof folder only, X drop. Evidence cites the new run's logs (proof folder `logs/`), the source on main 81a852b, or the tree 556e3130.

| # | Fact | Place | Evidence |
|---|---|---|---|
| 1 | The proxy strategy runs a play in any existing qube that has the name of the target's management disposable (`disp-mgmt-<target>`), without checking what that qube is. | V (sentence 1, no identifiers) | `_start_mgmt_disp_vm()` on main; arm logs 1.4.3 and main |
| 2 | When the play runs from dom0, that qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables. | V | `qubes-ansible-manage-policies` `create_policies()`; arm logs: qrexec lines `qubes.VMRootShell+: disp-mgmt-work -> work: allowed`, the service's line with `example_var` |
| 3 | Attacker: whoever prepares a backup; controls each restored qube's name and private volume; a restore keeps the names, also with `qvm-backup-restore --paranoid-mode`. | V (grounds) | backup-restore.log: paranoid restore, tags, class AppVM |
| 4 | Boundary: from the restored qube to root in `<target>`, an existing qube that was not in the backup. | V (grounds) | arm logs: the service from the backup's private volume logged `id -u` = 0 in `work` |
| 5 | Precondition: qubes-ansible installed in dom0 (optional package), such a restore, and a play from dom0 for that target. | V (grounds, one clause) | rpm_spec, README |
| 6 | From a management qube, the policy helper grants rules only to qubes created by that management qube, which a restored qube isn't. | V (one clause) | `check_tag()`; backup-restore.log tags |
| 7 | What was shown, one clause: on Qubes OS 4.3.2 with qubes-ansible 1.4.3 and with main, the restored qube's own service ran a command as root in the target. | V (grounds, one clause) | arm logs |
| 8 | Cause: the proxy looked the qube up by name and created a disposable only when none existed. | V | diff |
| 9 | Fix: a new disposable on every run, `disp-mgmt-` + up to 12 characters of the target + `-` + 8 random hex digits; qubesd refuses a taken name, so the play fails for that host instead of using another qube. | V | diff |
| 10 | Same scheme as the open QubesOS/qubes-mgmt-salt#50 for qubesctl. | V (one clause) | #50 diff |
| 11 | Behaviour change: a qrexec policy or script that names `disp-mgmt-<target>` no longer matches. | V (one sentence) | diff |
| 12 | Cleanup: after the disposable starts, each completed setup step is undone in reverse order even if a later step fails; on main a failure while adding the qrexec rules skipped the cleanup and left the disposable running, which with one disposable per run would repeat. | V (two sentences) | diff; in-process test on four arms (tests.log) |
| 13 | Limitation: with qubesd 4.3.53 a disposable that fails to start stays behind, halted; the qubesd fix is in 4.3.55. | V (one sentence) | fix-extra.log (live, 4.3.53); qubes-core-admin 3b2dcc1b in v4.3.55 (source) |
| 14 | Where it ran: Qubes OS 4.3.2, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36; 1.4.3 as shipped (signed RPM from R4.3 current) and test builds of main and this branch from `rpm_spec/qubes-ansible-host.spec.in`. | T | baseline/versions.txt, dom0-install.log, build logs |
| 15 | The four-arm table: 1.4.3, main, this branch, main again. | T | arm-*.log |
| 16 | Normal use on the branch: second run, two hosts (one with a 31-character name), management qube on main and branch; no disposable or policy line left after successful runs; the restored qube untouched. | T | fix-extra.log, mgmt-*.log |
| 17 | Tests: the two new tests on four arms; the whole `tests/qubes/test_proxy.py` on main and the branch; black. | T | tests.log, black logs |
| 18 | Not tested: qubesd 4.3.55 live; the full suite in a management qube (CI's mgmtvm job); the CLI suites. | T | - |
| 19 | Proof link. | T | proof folder |
| 20 | Trace folds: before (1.4.3), after (branch), revert (main), normal use, tests and lint. | F | logs |
| 21 | `Related to QubesOS/qubes-issues#11412`, `Models used:`, `Written with AI assistance.` | V (trailer, after the folds) | - |
| 22 | Lab details: bare metal, KSM state, host names, boot ids, lane qube names (mapped to roles in published logs). | P (environment section only) | baseline |
| 23 | How the bug was found, earlier rounds, earlier drafts, the lost logs. | X | - |
