The proxy strategy runs a play in any existing qube that has the name of the target's management DispVM, without checking what that qube is. It gives that qube qrexec rules to run commands as root in the target and sends it the play with the target's variables.

Security grounds: an attacker who prepares a backup controls the names and private volumes of the qubes in it, and `qvm-backup-restore --paranoid-mode` restores them under those names. A restored qube named `disp-mgmt-<target>` then gets root in `<target>`, an existing qube that wasn't in the backup, the next time dom0 runs a play for that target. This needs qubes-ansible installed in dom0, which is optional (once installed, the proxy is dom0's default strategy), and such a restore. I showed it on Qubes OS 4.3.2 with qubes-ansible 1.4.3 and with main.

The proxy looked the qube up by name and created a DispVM only when none existed. Now it creates a new DispVM on every run, named `disp-mgmt-` plus up to 12 characters of the target name and 8 random hex digits, as QubesOS/qubes-mgmt-salt#50 does for qubesctl. A qrexec policy or script that names `disp-mgmt-<target>` will no longer match. After the DispVM starts, the proxy undoes each setup step in reverse order, even if a later one fails. Before, a failure while adding the qrexec rules left the DispVM running.

| qubes-ansible in dom0 | restored `disp-mgmt-work` started by the play | file written as root in `work` |
|---|---|---|
| 1.4.3, main, and this branch reverted | yes | yes |
| this branch | no, a new `disp-mgmt-work-4b234e0e` ran the play | no |

I built each package from its commit with the repository's spec and installed it in dom0. Both new tests fail with 1.4.3, main and the revert and pass with this branch, and the other tests in `tests/qubes/test_proxy.py` give the same results on main and on this branch. qubesd 4.3.55 removes a DispVM that fails to start, but 4.3.53 keeps it halted. I haven't tested the strategy from a management qube. Logs, scripts and packages: PROOF_URL

FOLDS

Related to QubesOS/qubes-issues#11412

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, fix design by Claude Fable 5.1 and Claude Opus 5.5, patch, tests and end-to-end run by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.
