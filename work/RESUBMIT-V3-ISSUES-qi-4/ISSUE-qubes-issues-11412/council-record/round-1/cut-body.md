### Qubes OS release

4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1)

### Brief summary

An attacker who prepares an untrusted backup controls the names and private volumes of the qubes it restores. Even with `qvm-backup-restore --paranoid-mode`, they can use restored qubes to get root in an existing qube outside the backup. A restored qube only has to be named `disp-mgmt-<target>`. The next qubesctl run for `<target>` then uses that qube as its management DispVM. On 4.3.2, the restored qube's own `qubes.SaltLinuxVM` service wrote a file as root in the target. Nothing visible happens.

### Steps to reproduce

1. Prepare a backup with an AppVM named `disp-mgmt-work`. Its private volume has its own `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM`. The qube `work` already exists in dom0 and is not in the backup.
2. `qvm-backup-restore --paranoid-mode <backup-file>`
3. `sudo qubesctl --skip-dom0 --targets=work --show-output test.ping` (any qubesctl run that includes `work` works too, for example `--all`)

### Expected behavior

qubesctl creates its own temporary management DispVM for `work` and never uses a qube it didn't create.

### Actual behavior

qubesctl starts the restored qube and calls its Salt service, which writes a file as root in `work`. Test qubes are shown by role:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
  hi-from-restored-appvm
$ qvm-run -p -u root work 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
dom0 journal: INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
dom0 journal: qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
```

### Additional information

- Cause: qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target and doesn't check what that qube is. Qubes doesn't reserve the name. qubes-mgmt-salt main has the same code.
- The Salt documentation says each target is managed from a temporary qube, so "the compromise cannot spread from one qube to another". 
- Limitation: the attack needs a paranoid-mode restore, which is command line only and rare. A later qubesctl run must include the target.
- Check: run `qvm-ls --raw-list | grep '^disp-mgmt-'` while no qubesctl run is in progress. qubesctl removes its own management DispVM after each run. Before the next run, check each listed qube and remove it if needed. In the test it printed the restored qube.
- Fix: QubesOS/qubes-mgmt-salt#50
- Proof (scripts and full logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.
