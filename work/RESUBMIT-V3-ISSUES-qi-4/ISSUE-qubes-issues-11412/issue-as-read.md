# Untrusted backup qube named disp-mgmt-<target> gets root in <target> [sec:mid]

### Qubes OS release

4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1)

### Brief summary

An attacker who prepares an untrusted backup controls the restored qubes' names and private volumes. Even with `qvm-backup-restore --paranoid-mode`, they can get root in an existing qube outside the backup. A restored qube only has to be named `disp-mgmt-<target>`. The next qubesctl run for `<target>` uses that qube as its management DispVM. I reproduced this on 4.3.2: the restored qube's `qubes.SaltLinuxVM` service wrote a file as root in the target.

### Steps to reproduce

1. Prepare a backup with an AppVM named `disp-mgmt-work`. Its private volume has its own `/usr/local/etc/qubes-rpc/qubes.SaltLinuxVM`. `work` already exists in dom0 and isn't in the backup.
2. `qvm-backup-restore --paranoid-mode <backup-file>`
3. `sudo qubesctl --skip-dom0 --targets=work --show-output test.ping` (any qubesctl run that includes `work`)

### Expected behavior

qubesctl uses only a temporary management DispVM it creates for `work`.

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

- Cause: qubesctl selects the management DispVM by name alone. Qubes doesn't reserve the name. qubes-mgmt-salt main has the same code.
- The [Salt documentation](https://doc.qubes-os.org/en/latest/user/advanced-topics/salt.html#configuring-a-qube-s-system-from-dom0) says each target is managed from a temporary qube, so "the compromise cannot spread from one qube to another".
- Limitation: the attack requires a rare, command-line-only paranoid-mode restore and a later qubesctl run that includes the target.
- Check: run `qvm-ls --raw-list | grep '^disp-mgmt-'` when qubesctl is idle. qubesctl removes its own management DispVM after each run. Check each listed qube and remove it if needed before the next run. The check listed the restored qube in testing.
- Fix: QubesOS/qubes-mgmt-salt#50 makes qubesctl always create a new management DispVM.
- Proof (scripts and full logs): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Written with AI assistance: an AI agent found the bug, ran the test and wrote this text, and no person checked them by hand.
