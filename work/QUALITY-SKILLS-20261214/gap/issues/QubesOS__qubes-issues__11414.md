Target: https://github.com/QubesOS/qubes-issues/issues/11414 (no comments, nothing quoted; checked 14 Dec 2026)
Current visible words: 328. Proposed: see the count in GAP-REPORT.md.
What changes: the security-grounds paragraph shrinks to what the attacker controls and gets, and the policy mechanism moves to Additional information. The verbatim output is replaced by one sentence, because every line of it carries lab names (`e2e-u23v-priv-dvm`, `disp8670`, `U23V-...`). Re-run with role-named qubes if a verbatim block is wanted.

--- TITLE ---
Paranoid restore lets a backup pick any disposable template as default_dispvm [sec:low]

--- BODY ---
### Qubes OS release

Qubes OS 4.3.2 (qubes-core-dom0 4.3.53-1, qubes-core-admin-client 4.3.36-1). The same code is on `main`.

### Brief summary

A backup restored with `qvm-backup-restore --paranoid-mode` can make a restored qube read the private data of an existing disposable template that isn't in the backup.

Security grounds: whoever crafted the backup, or code that compromises the restore DisposableVM, can set a restored qube's `default_dispvm` to any existing disposable template. Once the user starts that qube, the default policy lets it start a disposable of that template without a prompt and read the template's private volume. Only templates other than the global default are exposed, and paranoid restore is rarely used, so this is minor.

### Steps to reproduce

1. Create a disposable template that isn't the global `default_dispvm`, and put a file in its `/home/user`.
2. In a qube without network, set `default_dispvm` to that template and add an `/rw/config/rc.local` that runs `qrexec-client-vm @dispvm qubes.VMShell` to read the file. Back up only this qube, then remove it.
3. Restore the backup with `qvm-backup-restore --paranoid-mode` and start the restored qube.

### Expected behavior

A restored qube's `default_dispvm` names only a disposable template restored from the same backup. Otherwise it stays at the default.

### Actual behavior

The restored qube keeps `default_dispvm` set to the existing template, starts a disposable of it at boot without a prompt, and prints the file (bare-metal Qubes OS 4.3.2, log in the record below).

### Additional information

`85-admin-backup-restore.policy` lets the restore DisposableVM set `default_dispvm`, and qubesd accepts any existing disposable template there. `qubes.VMShell * @anyvm @dispvm allow` in `90-default.policy` then allows the call. Fix: QubesOS/qubes-core-admin#1033. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a909faa89b21127c2e16b6ed7f483a15e2a9ebfe/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md

Written with AI assistance.
