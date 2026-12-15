# Fact list for the PR text (D1.1), with placement (V visible, F fold, P proof folder, X drop)

| # | Fact | Place | Evidence |
|---|---|---|---|
| 1 | The qubes_proxy strategy uses an existing qube named `disp-mgmt-<target>` as the management DispVM for `<target>` without checking what it is. | V | `qubes_proxy.py` on main 81a852b, `_start_mgmt_disp_vm()`; arms.log 1.4.3 and main |
| 2 | That qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables. | V | arms.log: `qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work`; stand-in lists `host_vars/work.yaml` with `example_var: from-the-inventory` |
| 3 | Attacker: whoever prepares a backup; controls each restored qube's name and private volume, also with `--paranoid-mode`. | V | setup.log: paranoid restore of `disp-mgmt-work` with its own `qubes.AnsibleVM`, `RESTORE exit 0`, tags `created-by-disp-backup-restore`, `restored-from-backup-at-2026-12-15` |
| 4 | Boundary: from the restored qube to root in an existing qube that wasn't in the backup. | V | arms.log: `uid=0(root)` in `work`, `written over qubes.VMRootShell from disp-mgmt-work` |
| 5 | Precondition: qubes-ansible installed in dom0 (optional package; once installed the proxy is dom0's default strategy, README "set as the default on dom0", spec `%post`), such a restore, and a play run from dom0 for that target (for a management qube, `check_tag()` requires the `created-by-<mgmtvm>` tag). | V (short) | README.md:51, rpm_spec `%post`, `qubes-ansible-manage-policies` `check_tag()` |
| 6 | Shown on Qubes OS 4.3.2 with qubes-ansible 1.4.3 (the dom0 package) and with main; not with this branch; again with the branch reverted. | V (table) | arms.log |
| 7 | Cause: the proxy looked the qube up by name and created a DispVM only when none existed. | V | diff |
| 8 | Fix: a new DispVM on every run, `disp-mgmt-` + up to 12 characters of the target + `-` + 8 random hex digits; qubesd refuses a taken name. | V | diff |
| 9 | Same scheme as QubesOS/qubes-mgmt-salt#50 for qubesctl. | V (one clause) | #50 diff |
| 10 | Each step after the DispVM starts is undone in reverse order even when a later step fails; before, a failure while adding the qrexec rules left the DispVM running. | V (one clause) | fail.log (main, round-2 build, branch); unit test |
| 11 | Behaviour change: a policy or script that names `disp-mgmt-<target>` no longer matches. | V | diff |
| 12 | Side effect: targets whose names share their first 21 characters no longer get the same DispVM name. | V (one clause) or F | mustkeep.log |
| 13 | Limitation: on qubesd 4.3.53 a DispVM that fails to start stays halted; qubesd 4.3.55 (current-testing) removes it (core-admin 3b2dcc1b). | V (one sentence) | fail.log, newqubesd.log |
| 14 | Untested: the strategy run from a management qube. | V (one clause) | - |
| 15 | Tests: the two new tests fail with 1.4.3, main and the revert and pass with the branch; `tests/qubes/test_proxy.py` gives the same results on main and the branch; the CLI tests that load the proxy pass on the branch; black clean. | V (one sentence) + F | tests.log, black output |
| 16 | Proof link. | V | proof folder |
| 17 | `Related to QubesOS/qubes-issues#11412`, `Models used:`, `Written with AI assistance.` | V (trailer) | - |
| 18 | Lab details: nested KVM, KSM, host names, boot ids, qube names other than roles. | P (environment section only), X in the PR | - |
| 19 | How the bug was found, earlier rounds, earlier drafts. | X | - |
