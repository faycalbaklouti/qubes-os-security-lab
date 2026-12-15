Target: https://github.com/QubesOS/qubes-issues/issues/11412 (no comments, nothing quoted; checked 14 Dec 2026)
Current visible words: 319. Proposed: see the count in GAP-REPORT.md.
What changes: the summary now opens with what qubesctl does wrong, and the grounds paragraph follows it (the user's 14 Dec request). The mechanism paragraph moves to Additional information. The verbatim output is replaced by one sentence, because it shows the lab qube name `e2e-u17r2-victim` and the file name `u17r2_root_proof`. Re-run with role names (`work`) to show it verbatim.

--- TITLE ---
qubesctl: a qube named disp-mgmt-<target> from an untrusted backup gets root in <target> [sec:mid]
(unchanged: it already names where the attacker comes from, which the user asked for on 14 Dec)

--- BODY ---
### Qubes OS release

Qubes OS 4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1). qubes-mgmt-salt `main` has the same code.

### Brief summary

qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for `<target>` and gives it root in `<target>`, without checking that qubesctl created it.

Security grounds: whoever prepared a backup you restore with `--paranoid-mode`, the mode for backups you don't trust, controls the restored qubes' names and private volumes. A restored qube named `disp-mgmt-<target>` gets root in `<target>`, an existing qube that was never in the backup, at the next qubesctl run for it. Shown live on Qubes OS 4.3.2 before the fix in QubesOS/qubes-mgmt-salt#50, and not after it.

### Steps to reproduce

1. With `qvm-backup-restore --paranoid-mode`, restore a backup that contains an AppVM named `disp-mgmt-work` with its own `qubes.SaltLinuxVM` service in its private volume.
2. Run `sudo qubesctl --skip-dom0 --targets=work state.highstate`, or any qubesctl run that includes `work`.

### Expected behavior

qubesctl creates its own management DispVM and never uses a qube it didn't create.

### Actual behavior

qubesctl starts the restored qube and calls its `qubes.SaltLinuxVM`. In the test, that service wrote a file as root in the target qube.

### Additional information

qubesctl adds qrexec rules that let the management DispVM call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and copies the target's rendered pillar into it. To check a system, run `qvm-ls --raw-list | grep '^disp-mgmt-'` while no qubesctl run is in progress. Any name it prints deserves a look. Fix: QubesOS/qubes-mgmt-salt#50. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Written with AI assistance.
