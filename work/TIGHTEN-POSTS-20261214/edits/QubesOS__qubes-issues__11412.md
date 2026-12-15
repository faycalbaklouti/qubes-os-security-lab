### Qubes OS release

Qubes OS 4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1). qubes-mgmt-salt main has the same code.

### Brief summary

qubesctl uses any existing qube named `disp-mgmt-<target>` as the management DispVM for that target without checking what it is, and lets it run commands as root in the target.

Security grounds: whoever prepared a backup restored with `qvm-backup-restore --paranoid-mode`, the mode for untrusted backups, controls each restored qube's name and private volume. A restored qube named `disp-mgmt-<target>` (the name isn't reserved) gets root in `<target>`, an existing qube that was never in the backup, on the next qubesctl run for it. Shown live on Qubes OS 4.3.2, before and after the fix in QubesOS/qubes-mgmt-salt#50.

### Steps to reproduce

1. Restore a backup with `qvm-backup-restore --paranoid-mode` that contains an AppVM named `disp-mgmt-<target>` (for example `disp-mgmt-work`) with its own `qubes.SaltLinuxVM` service in its private volume.
2. Run any qubesctl command that includes the target, for example `sudo qubesctl --skip-dom0 --targets=work state.highstate` or a run with `--all`.

### Expected behavior

qubesctl creates its own management DispVM and never uses a qube it didn't create.

### Actual behavior

qubesctl starts the restored qube and calls its `qubes.SaltLinuxVM`, which in the test wrote a file as root in the target.

<details><summary>Observed on Qubes OS 4.3.2 with qubes-mgmt-salt-admin-tools 4.2.4-1</summary>

```
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
```

</details>

### Additional information

Fix and before/after traces: QubesOS/qubes-mgmt-salt#50. To check a system, run `qvm-ls --raw-list | grep '^disp-mgmt-'` while no qubesctl run is in progress; qubesctl removes its own management DispVM when a run ends, so any name printed then deserves a look. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

Written with AI assistance.
