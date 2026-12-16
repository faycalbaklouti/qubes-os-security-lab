The proxy strategy runs a play in any existing qube that has the name of the target's management disposable, without checking what that qube is. When dom0 runs the play, that qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables.

Security grounds: an attacker who prepares a backup controls the names and private volumes of its qubes, and a restore keeps the names, also with `qvm-backup-restore --paranoid-mode`. A restored `disp-mgmt-<target>` then gets root in `<target>`, an existing qube outside the backup, when dom0 next runs a play for that target. This needs qubes-ansible, an optional package, in dom0. From a management qube, the policy helper grants rules only to qubes that management qube created. I observed the restored qube's own service run a command as root in the target with qubes-ansible 1.4.3 and with main.

The proxy looked the qube up by name and created a disposable only when none existed. Now it creates a new one on every run, named `disp-mgmt-` plus up to 12 characters of the target name, a hyphen and 8 random hex digits, as the open QubesOS/qubes-mgmt-salt#50 does for qubesctl. If that name is taken anyway, qubesd refuses to create the disposable and the play fails for that host. A qrexec policy or script that names `disp-mgmt-<target>` will no longer match.

On main, a failure while adding the qrexec rules skipped the cleanup and left the disposable running. With a new disposable on every run, that would happen again on each failed run. So once the disposable has started, the proxy undoes each completed setup step in reverse order, even when a later step fails. A disposable that fails to start stays behind, halted, with qubesd 4.3.53, but qubesd 4.3.55 removes it.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36) with qubes-ansible in dom0 in four steps: 1.4.3 as shipped, then main, this branch and main again, the last three built with `rpm_spec/qubes-ansible-host.spec.in`. A backup holding an app qube named `disp-mgmt-work`, whose private volume has its own `qubes.AnsibleVM`, was restored with `qvm-backup-restore --paranoid-mode`. That service only writes to a file in its own qube: the `example_var` value it finds in the play archive, and the output of `id -u` run in `work` over `qubes.VMRootShell`. Then it runs the template's service, so the play still completes.

| qubes-ansible in dom0 | qube that ran the play | the restored qube's service ran | `id -u` in `work` from it |
|---|---|---|---|
| 1.4.3 as shipped | `disp-mgmt-work` (restored) | RESULT | RESULT |
| main | `disp-mgmt-work` (restored) | RESULT | RESULT |
| this branch | `disp-mgmt-work-<8 hex digits>` (new) | RESULT | RESULT |
| main again | `disp-mgmt-work` (restored) | RESULT | RESULT |

With this branch, a second run, a play on two hosts (one with a 31-character name) and a play from a management qube set up as `ci/install_mgmtvm.sh` does RESULT. A disposable that couldn't start, because its template asked for more memory than the host has, RESULT with qubesd 4.3.53.

The two new tests RESULT. The whole `tests/qubes/test_proxy.py` RESULT. `black -l80 -v --diff --color --check --extend-exclude artifacts/ .` passes on main and on this branch.

Not tested: qubesd 4.3.55 (QubesOS/qubes-core-admin@3b2dcc1b; the statement about it comes from that commit), the whole test suite in a management qube, and the CLI tests.

Logs, scripts and package hashes: PROOF_URL

</details>

<details><summary>Before: qubes-ansible 1.4.3 as shipped</summary>

TRACE

</details>

<details><summary>After: this branch</summary>

TRACE

</details>

<details><summary>Revert: main, before and after this branch</summary>

TRACE

</details>

<details><summary>Normal use and a disposable that can't start</summary>

TRACE

</details>

<details><summary>Tests</summary>

TRACE

</details>

Related to QubesOS/qubes-issues#11412

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, fix design by Claude Fable 5.1 and Claude Opus 5.5, patch, tests, end-to-end run and text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
