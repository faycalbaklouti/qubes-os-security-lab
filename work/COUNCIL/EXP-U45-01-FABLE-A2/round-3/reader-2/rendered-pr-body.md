The proxy strategy accepts any existing qube named `disp-mgmt-<target>` as the target's management disposable. When dom0 runs the play, that qube gets qrexec rules to run commands as root in the target and receives the play with the target's variables.

Security grounds: whoever prepares an untrusted backup controls the names and private volumes of its qubes, and `qvm-backup-restore` keeps the names even with `--paranoid-mode`. So a restored `disp-mgmt-<target>` gets root in `<target>`, an existing qube outside the backup, when dom0 next runs a play for that target. This needs the optional qubes-ansible package in dom0. Plays from a management qube aren't affected: the policy helper grants rules only to disposables it created. On Qubes OS 4.3.2 with qubes-ansible 1.4.3, the restored qube's own service ran a command as root in the target and read its inventory variable.

The proxy now creates a new disposable on every run, named `disp-mgmt-` plus up to 12 characters of the target name, a hyphen and 8 random hex digits. The random part keeps a leftover disposable from blocking later runs. If the name is already in use, qubesd refuses creation and the play fails for that host. A qrexec policy or script that names `disp-mgmt-<target>` will no longer match.

After the disposable starts, the proxy undoes completed setup steps in reverse order if a later setup step fails. Currently, adding the qrexec rules can fail and leave the disposable running. With a new disposable per run, each such failure would leave another behind. qubesd 4.3.53 leaves a disposable halted if it fails to start. Since QubesOS/qubes-core-admin@3b2dcc1b, in 4.3.55, qubesd should delete it.

[collapsed: Testing and verification]

[collapsed: Before: qubes-ansible 1.4.3 as shipped]

[collapsed: main, before this branch]

[collapsed: After: this branch]

[collapsed: Revert: main again]

[collapsed: Normal use, a management qube, a failed setup step and a failed start]

[collapsed: Tests and black]

Related to QubesOS/qubes-issues#11412

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2, with no step checked by hand (models: code by Claude Opus 5.5; commit messages by Claude Fable 5.1 and Claude Opus 5.5; text by Claude Opus 5.5; review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
