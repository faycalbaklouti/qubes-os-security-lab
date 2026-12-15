Body of QubesOS/qubes-mgmt-salt#50 as of the snapshot of 14 Dec 15:59 UTC (visible part). Another lane is revising this PR's code and text.

The attacker is whoever prepared a backup you restore with `qvm-backup-restore --paranoid-mode`, the mode for backups you don't trust, and they control each restored qube's name and private volume. If they name one `disp-mgmt-<target>` (Qubes doesn't reserve that name), the next qubesctl run for `<target>` gives that qube root in `<target>`, an existing qube that was never in the backup. The Tested section below shows this live on Qubes OS 4.3.2, before and after this change.

qubesctl uses any existing qube named `disp-mgmt-<target>` as its management DispVM and doesn't check what it is. It adds qrexec rules that let the qube run `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the target's rendered pillar into it.

With this change `salt_call()` creates a new DispVM on every call, named `disp-mgmt-` plus the first 12 characters of the target name and 8 random hex digits. If that name is taken anyway, qubesd refuses to create the qube and the run fails without using it. The cleanup also removes the DispVM when it never started, and ignores `QubesVMNotFoundError` from `kill()` (see below).

Fixes QubesOS/qubes-issues#11412

### Tested

Qubes OS 4.3.2 nested under KVM, with qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15 and salt 3007.15. A backup holding an AppVM named `disp-mgmt-e2e-u17r2-victim` was restored with `qvm-backup-restore --paranoid-mode`. That qube carries its own `qubes.SaltLinuxVM`, which writes a file as root in whatever target it is given. Then `qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping` ran once per package:

| qubes-mgmt-salt-admin-tools | qubesctl used the restored qube | file written as root in the target |
|---|---|---|
| 4.2.4-1, as shipped in Qubes OS 4.3.2 | yes | yes |
| built from main (f3619c8a) | yes | yes |
| built from this PR | no, it created `disp-mgmt-e2e-u17r2-vi-0a57453e` | no |
| built from this PR with the commit reverted | yes | yes |

With 4.3.2's package:

```
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
```

With this PR:

```
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
      True
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
```

Cutting the name to 31 characters also gave the same DispVM name to two targets whose names share their first 21 characters. On main, running two such targets at once failed the second one with `VM disp-mgmt-e2e-u17r2-sharedprefi already exists`. With this change each got its own DispVM and both returned `True`.

Normal use also worked with this change: an AppVM, a Fedora template and a Debian template as targets, `state.highstate` with a user top file and pillar, a dom0-only run, and a management DispVM template that can't be used (clear error, nothing left behind). After all runs no qubesctl qrexec rule and no management DispVM was left.

### Start failures and QubesOS/qubes-issues#10243

When the management DispVM can't start, qubesd on main removes it right away (core-admin 4a97c1bf, on release4.3 since 3b2dcc1b). The cleanup's `kill()` then failed with `No such domain`, and that error replaced the real one, which is what #10243 reports. With 4.3.2's qubesd changed to remove the failed disposable the same way, main's qubesctl printed `ERROR (exception No such domain: 'disp-mgmt-e2e-u17r2-plain')` and this PR printed `ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df')`.

Unchanged, 4.3.2's qubesd keeps the failed disposable. The old code then shows the real error but leaves a halted `disp-mgmt-<target>` behind, which the next run would use again; this PR removes it. The other error in #10243 (`retcode: 126`, `Request refused`) comes from qrexec when the target itself can't start, and this PR doesn't change it.

Related to QubesOS/qubes-issues#10243

### What else changes

- The name keeps 12 characters of the target name instead of 21, plus the random suffix. A policy line or script of your own that names `disp-mgmt-<target>` stops matching. Step 3 of the Debugging section in the Salt documentation ("Open terminal in disp-mgmt-qube_NAME") now needs the actual name, for example from `qvm-ls --raw-list | grep '^disp-mgmt-'`.
- Each run creates its own set of dom0 log files. qubesd on main removes them with the qube (core-admin 01e36751); on 4.3.2 they stay in `/var/log/qubes`, `/var/log/xen/console` and `/var/log/libvirt/libxl`.
- A `disp-mgmt-<target>` left behind by an interrupted run of the old code is no longer picked up by later runs.

4.3 is affected (first row of the table). The commit doesn't cherry-pick onto release4.3 as is, because d8a2787 moved the policy setup into the `try` block on main only, so a backport needs that context adjusted.

Not tested: qubesd from main. The packages built from main ran on a 4.3.2 dom0, whose qrexec reads `/run/qubes/policy.d`. Salt states that need network access weren't run. Two templates at once didn't finish in the nested lab for lack of CPU, so the templates ran one at a time. The failure between creating and starting the DispVM was injected in a live dom0.

Full record with all logs, scripts and RPM hashes:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md

[folded traces and trailer lines left out of this copy]
