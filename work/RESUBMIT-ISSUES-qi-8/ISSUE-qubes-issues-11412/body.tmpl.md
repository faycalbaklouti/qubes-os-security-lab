### Qubes OS release

Qubes OS 4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1)

### Brief summary

An attacker whose backup the user restores in paranoid mode can run commands as root in an existing qube that was never part of the backup. The backup sets the name and the private volume of each restored qube, so the attacker controls both. If one is named `disp-mgmt-<target>`, the next qubesctl run for `<target>` uses it as its management DispVM. That qube is allowed to run commands as root in the target. Both steps are opt-in: a restore with `qvm-backup-restore --paranoid-mode`, the mode for backups you don't trust, and a later qubesctl run that includes that qube. Shown on Qubes OS 4.3.2 in a KVM VM: the restored qube wrote a file as root in the target.

### Steps to reproduce

1. Create an AppVM named `disp-mgmt-work`.
2. Give it its own `qubes.SaltLinuxVM` in `/usr/local/etc/qubes-rpc/` ([the one I used](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/scripts/qubes.SaltLinuxVM)).
3. Back it up with `qvm-backup`, then remove it.
4. Restore the backup with `qvm-backup-restore --paranoid-mode`.
5. As root in dom0, run `qubesctl --skip-dom0 --targets=work --show-output test.ping`, where `work` is an existing qube.

### Expected behavior

qubesctl starts a temporary qube of its own for each target, as the [Salt documentation](https://doc.qubes-os.org/en/latest/user/advanced-topics/salt.html#configuring-a-qube-s-system-from-dom0) describes, and never uses a qube that already exists.

### Actual behavior

qubesctl starts the restored qube and calls its `qubes.SaltLinuxVM`. In this test that service wrote a file as root in `work`:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-appvm
$ qvm-run -p -u root work 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
```

### Additional information

The fix and its tests are in QubesOS/qubes-mgmt-salt#50.

To check a system, run `qvm-ls --raw-list | grep '^disp-mgmt-'` while qubesctl isn't running. qubesctl removes its management DispVM when a run ends, so look at any qube this prints and remove it before the next run.

Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

<details><summary>The run on Qubes OS 4.3.2 as shipped (excerpt of logs/arm-stock.log; the test qubes are shown as work and disp-mgmt-work)</summary>

```
{{FOLD_STOCK}}
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5 and Gemini 4 Neon, review by {{REVIEWERS}}, text by Claude Fable 5.2.

Written with AI assistance.
