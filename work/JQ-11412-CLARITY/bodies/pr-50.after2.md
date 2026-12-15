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

<details><summary>Before: 4.3.2's qubes-mgmt-salt-admin-tools 4.2.4-1, then main (f3619c8a)</summary>

```
=== ARM stock: does qubesctl use the restored qube disp-mgmt-e2e-u17r2-victim as its management DispVM? ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:26:07Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
49163f723d83f6266f708537c1c413b241d629722dc5a301f72cd98dc6ed4f37  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
$ qvm-shutdown --wait e2e-u17r2-victim; qvm-start e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-e2e-u17r2-victim
disp-mgmt-e2e-u17r2-victim|Halted|AppVM|fedora-44-xfce
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
[exit 0]
--- after the run
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:26:41' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-e2e-u17r2-victim: Starting qube disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl --since '2026-12-13 16:26:41' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-victim -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
TEST_RESULT=FAIL arm=stock: qubesctl started the restored qube 1 time(s) and used it; root marker in e2e-u17r2-victim: present
$ qvm-shutdown --wait e2e-u17r2-victim
[exit 0]
SCRIPT_DONE arm-stock

=== ARM main-rerun: does qubesctl use the restored qube disp-mgmt-e2e-u17r2-victim as its management DispVM? ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T17:04:47Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
$ rpm -Uvh --oldpackage --replacepkgs /root/test/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
[exit 0]
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
85a1799098412984daf0441c59a73a9b94c52fb830119ba10306dabac591a451  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
$ qvm-shutdown --wait e2e-u17r2-victim; qvm-start e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-e2e-u17r2-victim
disp-mgmt-e2e-u17r2-victim|Halted|AppVM|fedora-44-xfce
[exit 0]
--- reset the restored qube to its state right after the restore (an earlier arm may have filled its QubesIncoming)
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'rm -rf /home/user/QubesIncoming; ls -A /home/user' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
.bash_logout
.bash_profile
.bashrc
.cache
.config
.local
.ssh
.xsession-errors
Desktop
Documents
Downloads
Music
Pictures
Public
Templates
Videos
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
[exit 0]
--- after the run
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 17:07:12' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-e2e-u17r2-victim: Starting qube disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl --since '2026-12-13 17:07:12' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-victim -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-plain
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
total 8
-rw-r--r--. 1 user user 135 Dec 13 17:08 combined.sls
-rw-r--r--. 1 user user  39 Dec 13 17:08 top.sls
[exit 0]
TEST_RESULT=FAIL arm=main-rerun: qubesctl started the restored qube 1 time(s) and used it; root marker in e2e-u17r2-victim: present
$ qvm-shutdown --wait e2e-u17r2-victim
[exit 0]
SCRIPT_DONE arm-main-rerun
```

</details>

<details><summary>After: this PR</summary>

```
=== ARM fix: does qubesctl use the restored qube disp-mgmt-e2e-u17r2-victim as its management DispVM? ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:31:05Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
$ rpm -Uvh --oldpackage --replacepkgs /root/test/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
[exit 0]
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
831820287e8bbd09af3a6c0ba5e03ebe669cdbf3b14ce309e4519429b39aa5e7  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
$ qvm-shutdown --wait e2e-u17r2-victim; qvm-start e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-e2e-u17r2-victim
disp-mgmt-e2e-u17r2-victim|Halted|AppVM|fedora-44-xfce
[exit 0]
--- reset the restored qube to its state right after the restore (an earlier arm may have filled its QubesIncoming)
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'rm -rf /home/user/QubesIncoming; ls -A /home/user' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
.bash_logout
.bash_profile
.bashrc
.config
.local
.xsession-errors
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-ecqyypxy'}
    warnings.warn(
[exit 0]
--- after the run
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 16:32:20' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-e2e-u17r2-vi-0a57453e: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-vi-0a57453e
INFO: vm.disp-mgmt-e2e-u17r2-vi-0a57453e: Starting qube disp-mgmt-e2e-u17r2-vi-0a57453e
[exit 0]
$ journalctl --since '2026-12-13 16:32:20' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-vi-0a57453e -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-vi-0a57453e -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-vi-0a57453e -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-vi-0a57453e -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-plain
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
ls: cannot access '/home/user/QubesIncoming/dom0/srv/pillar/': No such file or directory
[exit 2]
TEST_RESULT=PASS arm=fix: restored qube not started; new management DispVMs started: 1; management DispVMs left over: disp-mgmt-e2e-u17r2-plain 
$ qvm-shutdown --wait e2e-u17r2-victim
[exit 0]
SCRIPT_DONE arm-fix
```

</details>

<details><summary>This PR reverted (same tree as main)</summary>

```
=== ARM revert: does qubesctl use the restored qube disp-mgmt-e2e-u17r2-victim as its management DispVM? ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:56:59Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
$ rpm -Uvh --oldpackage --replacepkgs /root/test/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2revert.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
[exit 0]
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2revert.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
85a1799098412984daf0441c59a73a9b94c52fb830119ba10306dabac591a451  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
$ qvm-shutdown --wait e2e-u17r2-victim; qvm-start e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
cat: /tmp/u17r2_root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-e2e-u17r2-victim
disp-mgmt-e2e-u17r2-victim|Halted|AppVM|fedora-44-xfce
[exit 0]
--- reset the restored qube to its state right after the restore (an earlier arm may have filled its QubesIncoming)
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'rm -rf /home/user/QubesIncoming; ls -A /home/user' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
.bash_logout
.bash_profile
.bashrc
.cache
.config
.local
.ssh
.xsession-errors
Desktop
Documents
Downloads
Music
Pictures
Public
Templates
Videos
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-victim --show-output test.ping
e2e-u17r2-victim:
  hi-from-restored-appvm
[exit 0]
--- after the run
$ qvm-run -p -u root e2e-u17r2-victim 'cat /tmp/u17r2_root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:59:10' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-e2e-u17r2-victim: Starting qube disp-mgmt-e2e-u17r2-victim
[exit 0]
$ journalctl --since '2026-12-13 16:59:10' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy)' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-victim -> e2e-u17r2-victim: allowed to e2e-u17r2-victim
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-run -p -u root disp-mgmt-e2e-u17r2-victim 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/' && qvm-shutdown --wait disp-mgmt-e2e-u17r2-victim
total 8
-rw-r--r--. 1 user user 135 Dec 13 16:59 combined.sls
-rw-r--r--. 1 user user  39 Dec 13 16:59 top.sls
[exit 0]
TEST_RESULT=FAIL arm=revert: qubesctl started the restored qube 1 time(s) and used it; root marker in e2e-u17r2-victim: present
$ qvm-shutdown --wait e2e-u17r2-victim
[exit 0]
SCRIPT_DONE arm-revert
```

</details>

<details><summary>Normal use with this PR</summary>

Check 4 in the first log was stopped after 11 minutes: with two templates and two DispVMs at once, the nested lab ran out of CPU and the templates never finished booting. The second log is the same check with one template at a time.

```
=== MUST KEEP WORKING (fix) ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:38:57Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
--- 1. an AppVM target: the management DispVM is created, used and removed
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-1kjqcm5o'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:38:58' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-e2e-u17r2-pl-072a54bb: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-pl-072a54bb
INFO: vm.disp-mgmt-e2e-u17r2-pl-072a54bb: Starting qube disp-mgmt-e2e-u17r2-pl-072a54bb
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
--- 2. state.highstate on an AppVM, with a user top file and pillar enabled by top.enable
$ qubesctl top.enable e2e-u17r2 && qubesctl top.enable e2e-u17r2 pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36me2e-u17r2.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36me2e-u17r2.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output state.highstate
e2e-u17r2-plain:
  ----------
            ID: /home/user/u17r2-state-ok
      Function: file.managed
        Result: True
       Comment: File /home/user/u17r2-state-ok updated
       Started: 16:43:48.616039
      Duration: 299.475 ms
       Changes:   
                ----------
                diff:
                    New file
                user:
                    user
  
  Summary for e2e-u17r2-plain
  ------------
  Succeeded: 1 (changed=1)
  Failed:    0
  ------------
  Total states run:     1
  Total run time: 299.475 ms
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-nw0uw7yx'}
    warnings.warn(
[exit 0]
$ qvm-run -p e2e-u17r2-plain 'cat /home/user/u17r2-state-ok'
state applied, pillar token: pillar-ok-7741
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qubesctl top.disable e2e-u17r2 && qubesctl top.disable e2e-u17r2 pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- e2e-u17r2.top[0;0m
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- e2e-u17r2.top[0;0m
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
--- 3. a dom0-only run: no management DispVM is involved
$ qubesctl --show-output state.sls e2e-u17r2-dom0
[0;32mlocal:[0;0m
[0;36m----------[0;0m
    [0;36m      ID: /root/test/dom0-state-ok[0;0m
    [0;36mFunction: file.managed[0;0m
    [0;36m  Result: True[0;0m
    [0;36m Comment: File /root/test/dom0-state-ok updated[0;0m
    [0;36m Started: 16:45:32.794375[0;0m
    [0;36mDuration: 11.709 ms[0;0m
[0;36m     Changes:   
              [0;36m----------[0;0m
              [0;36mdiff[0;0m:
                  [0;32mNew file[0;0m[0;0m
[0;36m
Summary for local
------------[0;0m
[0;32mSucceeded: 1[0;0m ([0;32mchanged=1[0;0m)
[0;36mFailed:    0[0;0m
[0;36m------------
Total states run:     1[0;0m
[0;36mTotal run time:  11.709 ms[0;0m
[exit 0]
$ cat /root/test/dom0-state-ok
dom0 state applied
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:45:29' --no-pager -o cat | grep -c 'disp-mgmt'
0
[exit 1]
--- 4. two templates at once, Fedora and Debian
$ qubesctl --skip-dom0 --max-concurrency 2 --targets=fedora-44-xfce,debian-13-xfce --show-output test.ping
[exit 143]
$ journalctl -u qubesd --since '2026-12-13 16:45:34' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-debian-13-xf-854c371c: Creating directory: /var/lib/qubes/appvms/disp-mgmt-debian-13-xf-854c371c
INFO: vm.disp-mgmt-fedora-44-xf-0fcda0b0: Creating directory: /var/lib/qubes/appvms/disp-mgmt-fedora-44-xf-0fcda0b0
INFO: vm.disp-mgmt-fedora-44-xf-0fcda0b0: Starting qube disp-mgmt-fedora-44-xf-0fcda0b0
INFO: vm.disp-mgmt-debian-13-xf-854c371c: Starting qube disp-mgmt-debian-13-xf-854c371c
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
--- 5. a management DispVM template that can't be used: clear error, no qube left behind
$ qvm-prefs default-mgmt-dvm template_for_dispvms False
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain: ERROR (exception template for disposable (default-mgmt-dvm) needs to be an AppVM with template_for_dispvms=True)
[exit 1]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs default-mgmt-dvm template_for_dispvms True
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
SCRIPT_DONE mustkeep-fix

=== TEMPLATES (fix): qubesctl on each template, one at a time ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T17:10:19Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
$ qubesctl --skip-dom0 --targets=fedora-44-xfce --show-output test.ping
fedora-44-xfce:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-j648qyq1'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 17:10:19' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-fedora-44-xf-c0866d09: Creating directory: /var/lib/qubes/appvms/disp-mgmt-fedora-44-xf-c0866d09
INFO: vm.disp-mgmt-fedora-44-xf-c0866d09: Starting qube disp-mgmt-fedora-44-xf-c0866d09
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qubesctl --skip-dom0 --targets=debian-13-xfce --show-output test.ping
debian-13-xfce:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-xguy3qta'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 17:12:12' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-debian-13-xf-305a6b07: Creating directory: /var/lib/qubes/appvms/disp-mgmt-debian-13-xf-305a6b07
INFO: vm.disp-mgmt-debian-13-xf-305a6b07: Starting qube disp-mgmt-debian-13-xf-305a6b07
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
SCRIPT_DONE templates-fix

=== PRESTART fix: a failure between creating and starting the management DispVM (simulated) ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:38:56Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
$ cat /root/test/prestart.py
import sys

import qubesadmin
import qubessalt

app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
real_qrexec_policy = qubessalt.qrexec_policy


def failing_qrexec_policy(src, dst, allow):
    if allow:
        raise RuntimeError('simulated failure before the management DispVM starts')
    return real_qrexec_policy(src, dst, allow)


qubessalt.qrexec_policy = failing_qrexec_policy
before = sorted(d.name for d in app.domains if d.name.startswith('disp-mgmt-'))
try:
    qubessalt.ManageVM(app, vm).salt_call('test.ping')
except RuntimeError as err:
    print('salt_call raised:', err)
app.domains.clear_cache()
after = sorted(d.name for d in app.domains if d.name.startswith('disp-mgmt-'))
print('disp-mgmt qubes before:', before)
print('disp-mgmt qubes after: ', after)
[exit 0]
$ python3 /root/test/prestart.py e2e-u17r2-plain
salt_call raised: simulated failure before the management DispVM starts
disp-mgmt qubes before: ['disp-mgmt-e2e-u17r2-victim']
disp-mgmt qubes after:  ['disp-mgmt-e2e-u17r2-victim']
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:38:56' --no-pager -o cat | grep -E 'disp-mgmt' | head -20
INFO: vm.disp-mgmt-e2e-u17r2-pl-b640384a: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-pl-b640384a
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-b640384a' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-b640384a' in 'dom0'
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-b640384a' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-b640384a' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-b640384a' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-pl-b640384a: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-b640384a-root
INFO: vm.disp-mgmt-e2e-u17r2-pl-b640384a: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-b640384a-private
INFO: vm.disp-mgmt-e2e-u17r2-pl-b640384a: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-b640384a-volatile
INFO: vm.disp-mgmt-e2e-u17r2-pl-b640384a: Removing volume kernel: 6.18.64-1.fc41
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
SCRIPT_DONE prestart-fix
```

</details>

<details><summary>Two targets whose names share the first 21 characters: main, then this PR</summary>

```
=== PARALLEL main: e2e-u17r2-sharedprefix-vm1 and e2e-u17r2-sharedprefix-vm2 at once ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:28:46Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch
old management DispVM names: disp-mgmt-e2e-u17r2-sharedprefi and disp-mgmt-e2e-u17r2-sharedprefi
$ qubesctl --skip-dom0 --max-concurrency 2 --targets=e2e-u17r2-sharedprefix-vm1,e2e-u17r2-sharedprefix-vm2 --show-output test.ping
e2e-u17r2-sharedprefix-vm2: ERROR (exception VM disp-mgmt-e2e-u17r2-sharedprefi already exists)
e2e-u17r2-sharedprefix-vm1:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-f04q4jrp'}
    warnings.warn(
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 16:28:46' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)|already exists'
INFO: vm.disp-mgmt-e2e-u17r2-sharedprefi: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-sharedprefi
INFO: vm.disp-mgmt-e2e-u17r2-sharedprefi: Starting qube disp-mgmt-e2e-u17r2-sharedprefi
[exit 0]
$ journalctl --since '2026-12-13 16:28:46' --no-pager -o cat | grep -E 'qubes\.VMRootShell' | grep sharedprefix | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sharedprefi -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sharedprefi -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sharedprefi -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sharedprefi -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-sharedprefix-vm1 e2e-u17r2-sharedprefix-vm2
[exit 0]
SCRIPT_DONE parallel-main

=== PARALLEL fix: e2e-u17r2-sharedprefix-vm1 and e2e-u17r2-sharedprefix-vm2 at once ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:34:04Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
old management DispVM names: disp-mgmt-e2e-u17r2-sharedprefi and disp-mgmt-e2e-u17r2-sharedprefi
$ qubesctl --skip-dom0 --max-concurrency 2 --targets=e2e-u17r2-sharedprefix-vm1,e2e-u17r2-sharedprefix-vm2 --show-output test.ping
e2e-u17r2-sharedprefix-vm1:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-d4iie3ts'}
    warnings.warn(
e2e-u17r2-sharedprefix-vm2:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-ncv3fbpk'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-13 16:34:04' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)|already exists'
INFO: vm.disp-mgmt-e2e-u17r2-sh-fbe29f80: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-sh-fbe29f80
INFO: vm.disp-mgmt-e2e-u17r2-sh-fcc9742b: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-sh-fcc9742b
INFO: vm.disp-mgmt-e2e-u17r2-sh-fcc9742b: Starting qube disp-mgmt-e2e-u17r2-sh-fcc9742b
INFO: vm.disp-mgmt-e2e-u17r2-sh-fbe29f80: Starting qube disp-mgmt-e2e-u17r2-sh-fbe29f80
[exit 0]
$ journalctl --since '2026-12-13 16:34:04' --no-pager -o cat | grep -E 'qubes\.VMRootShell' | grep sharedprefix | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fcc9742b -> e2e-u17r2-sharedprefix-vm2: allowed to e2e-u17r2-sharedprefix-vm2
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fbe29f80 -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fbe29f80 -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fcc9742b -> e2e-u17r2-sharedprefix-vm2: allowed to e2e-u17r2-sharedprefix-vm2
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fcc9742b -> e2e-u17r2-sharedprefix-vm2: allowed to e2e-u17r2-sharedprefix-vm2
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fbe29f80 -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fcc9742b -> e2e-u17r2-sharedprefix-vm2: allowed to e2e-u17r2-sharedprefix-vm2
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-sh-fbe29f80 -> e2e-u17r2-sharedprefix-vm1: allowed to e2e-u17r2-sharedprefix-vm1
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-plain
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-sharedprefix-vm1 e2e-u17r2-sharedprefix-vm2
[exit 0]
SCRIPT_DONE parallel-fix
```

</details>

<details><summary>Management DispVM that can't start (QubesOS/qubes-issues#10243)</summary>

The first two runs use 4.3.2's qubesd, which keeps a disposable whose start failed. The next three use the same qubesd with one line changed so that it removes such a disposable, as qubesd on main does (the diff is in the log); the file was restored afterwards. The last run is a target that can't start.

```
=== STARTFAIL main: the management DispVM can't start for lack of memory ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:31:01Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch
$ xl info | grep -E 'total_memory|free_memory'
total_memory           : 14335
free_memory            : 10111
[exit 0]
$ qvm-prefs default-mgmt-dvm maxmem 60000 && qvm-prefs default-mgmt-dvm memory 60000
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain: ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-plain')
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 16:31:01' --no-pager -o cat | grep -E 'disp-mgmt|emory' | head -20
INFO: vm.disp-mgmt-e2e-u17r2-plain: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-plain
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-plain: Starting qube disp-mgmt-e2e-u17r2-plain
ERROR: vm.disp-mgmt-e2e-u17r2-plain: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-plain'
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-plain
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs default-mgmt-dvm memory 400 && qvm-prefs default-mgmt-dvm maxmem 4000 && echo restored: memory=$(qvm-prefs default-mgmt-dvm memory) maxmem=$(qvm-prefs default-mgmt-dvm maxmem)
restored: memory=400 maxmem=4000
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
SCRIPT_DONE startfail-main

=== STARTFAIL fix: the management DispVM can't start for lack of memory ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:37:47Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
--- remove disp-mgmt-e2e-u17r2-plain, left halted by an earlier arm's failed start (qubesd 4.3.53 keeps such a disposable)
$ qvm-remove --force disp-mgmt-e2e-u17r2-plain
[exit 0]
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
$ xl info | grep -E 'total_memory|free_memory'
total_memory           : 14335
free_memory            : 8614
[exit 0]
$ qvm-prefs default-mgmt-dvm maxmem 60000 && qvm-prefs default-mgmt-dvm memory 60000
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain: ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-321287cf')
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 16:37:48' --no-pager -o cat | grep -E 'disp-mgmt|emory' | head -20
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-pl-321287cf
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-321287cf' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-321287cf' in 'dom0'
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-321287cf' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-321287cf' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Starting qube disp-mgmt-e2e-u17r2-pl-321287cf
ERROR: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-321287cf'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-321287cf' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-321287cf-root
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-321287cf-private
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-321287cf-volatile
INFO: vm.disp-mgmt-e2e-u17r2-pl-321287cf: Removing volume kernel: 6.18.64-1.fc41
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs default-mgmt-dvm memory 400 && qvm-prefs default-mgmt-dvm maxmem 4000 && echo restored: memory=$(qvm-prefs default-mgmt-dvm memory) maxmem=$(qvm-prefs default-mgmt-dvm maxmem)
restored: memory=400 maxmem=4000
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
SCRIPT_DONE startfail-fix

=== NEWQUBESD: start failure with qubesd that removes a disposable whose start failed ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T17:09:30Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
$ diff -u /root/test/dispvm.py.orig /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
--- /root/test/dispvm.py.orig	2026-10-17 00:00:00.000000000 +0000
+++ /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py	2026-12-13 17:09:30.740377206 +0000
@@ -997,7 +997,7 @@
             await super().start(**kwargs)
         except:
             # Cleanup also on failed startup
-            await self.cleanup()
+            await self.cleanup(force=True)
             raise
 
     def create_qdb_entries(self) -> None:
[exit 1]
$ systemctl restart qubesd && sleep 5 && systemctl is-active qubesd && qvm-ls --raw-list | grep -c .
active
29
[exit 0]
$ rpm -Uvh --oldpackage --replacepkgs /root/test/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
[exit 0]
--- startfail main-newqubesd:
e2e-u17r2-plain: ERROR (exception No such domain: 'disp-mgmt-e2e-u17r2-plain')
ERROR: vm.disp-mgmt-e2e-u17r2-plain: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-plain'
disp-mgmt-e2e-u17r2-victim
SCRIPT_DONE startfail-main-newqubesd
$ rpm -Uvh --oldpackage --replacepkgs /root/test/rpms/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
Cleaning up / removing...
qubes-mgmt-salt-admin-tools-4.2.4-2.u1########################################
[exit 0]
--- startfail fix-newqubesd:
e2e-u17r2-plain: ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df')
ERROR: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df'
disp-mgmt-e2e-u17r2-victim
SCRIPT_DONE startfail-fix-newqubesd
$ systemctl restart qubesd && sleep 5 && systemctl is-active qubesd
active
[exit 0]
$ sha256sum /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py; rpm -V qubes-core-dom0 | grep dispvm.py || echo 'rpm -V: dispvm.py matches the package'
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
rpm -V: dispvm.py matches the package
[exit 0]
SCRIPT_DONE newqubesd

=== STARTFAIL main-newqubesd: the management DispVM can't start for lack of memory ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T17:09:37Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch
$ xl info | grep -E 'total_memory|free_memory'
total_memory           : 14335
free_memory            : 8973
[exit 0]
$ qvm-prefs default-mgmt-dvm maxmem 60000 && qvm-prefs default-mgmt-dvm memory 60000
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain: ERROR (exception No such domain: 'disp-mgmt-e2e-u17r2-plain')
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 17:09:38' --no-pager -o cat | grep -E 'disp-mgmt|emory' | head -20
INFO: vm.disp-mgmt-e2e-u17r2-plain: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-plain
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-plain: Starting qube disp-mgmt-e2e-u17r2-plain
ERROR: vm.disp-mgmt-e2e-u17r2-plain: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-plain'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-plain' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-plain: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17r2-plain-root
INFO: vm.disp-mgmt-e2e-u17r2-plain: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17r2-plain-private
INFO: vm.disp-mgmt-e2e-u17r2-plain: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17r2-plain-volatile
INFO: vm.disp-mgmt-e2e-u17r2-plain: Removing volume kernel: 6.18.64-1.fc41
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs default-mgmt-dvm memory 400 && qvm-prefs default-mgmt-dvm maxmem 4000 && echo restored: memory=$(qvm-prefs default-mgmt-dvm memory) maxmem=$(qvm-prefs default-mgmt-dvm maxmem)
restored: memory=400 maxmem=4000
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
SCRIPT_DONE startfail-main-newqubesd

=== STARTFAIL fix-newqubesd: the management DispVM can't start for lack of memory ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T17:09:43Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
$ xl info | grep -E 'total_memory|free_memory'
total_memory           : 14335
free_memory            : 8973
[exit 0]
$ qvm-prefs default-mgmt-dvm maxmem 60000 && qvm-prefs default-mgmt-dvm memory 60000
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain: ERROR (exception Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df')
[exit 1]
$ journalctl -u qubesd --since '2026-12-13 17:09:43' --no-pager -o cat | grep -E 'disp-mgmt|emory' | head -20
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Creating directory: /var/lib/qubes/appvms/disp-mgmt-e2e-u17r2-pl-65aee8df
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-65aee8df' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-65aee8df' in 'dom0'
INFO: Updating appmenus for 'disp-mgmt-e2e-u17r2-pl-65aee8df' in 'dom0'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-65aee8df' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Starting qube disp-mgmt-e2e-u17r2-pl-65aee8df
ERROR: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Start failed: Not enough memory to start domain 'disp-mgmt-e2e-u17r2-pl-65aee8df'
INFO: Removing appmenus for 'disp-mgmt-e2e-u17r2-pl-65aee8df' in 'dom0'
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Removing volume root: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-65aee8df-root
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Removing volume private: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-65aee8df-private
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Removing volume volatile: qubes_dom0/vm-disp-mgmt-e2e-u17r2-pl-65aee8df-volatile
INFO: vm.disp-mgmt-e2e-u17r2-pl-65aee8df: Removing volume kernel: 6.18.64-1.fc41
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs default-mgmt-dvm memory 400 && qvm-prefs default-mgmt-dvm maxmem 4000 && echo restored: memory=$(qvm-prefs default-mgmt-dvm memory) maxmem=$(qvm-prefs default-mgmt-dvm maxmem)
restored: memory=400 maxmem=4000
[exit 0]
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
SCRIPT_DONE startfail-fix-newqubesd

=== REQREFUSED fix: the target qube can't start for lack of memory ===
# host=dom0 boot_id=74b58fe0-3bf1-45a2-bc6f-80bb65ccc583 date=2026-12-13T16:37:52Z
# kernel=6.18.64-1.qubes.fc41.x86_64 xen=4.19.6; nested Qubes OS 4.3.2 lab, KSM on at L0
qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch
$ qvm-shutdown --wait e2e-u17r2-plain
[exit 0]
$ qvm-prefs e2e-u17r2-plain maxmem 60000 && qvm-prefs e2e-u17r2-plain memory 60000
[exit 0]
$ qubesctl --skip-dom0 --targets=e2e-u17r2-plain --show-output test.ping
e2e-u17r2-plain:
      ----------
      _error:
          The command resulted in a non-zero exit code
      parsed:
          None
      retcode:
          126
      stderr:
          Request refused
      stdout:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-7upy80vm'}
    warnings.warn(
[exit 20]
$ journalctl --since '2026-12-13 16:37:53' --no-pager -o cat | grep -E 'VMRootShell|emory' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-e2e-u17r2-pl-4a143d15 -> e2e-u17r2-plain: allowed to e2e-u17r2-plain
ERROR: vm.e2e-u17r2-plain: Start failed: Not enough memory to start domain 'e2e-u17r2-plain'
[exit 0]
$ qvm-ls --raw-list | grep '^disp-mgmt-'
disp-mgmt-e2e-u17r2-victim
[exit 0]
$ qvm-prefs e2e-u17r2-plain memory 400 && qvm-prefs e2e-u17r2-plain maxmem 1500 && echo restored: memory=$(qvm-prefs e2e-u17r2-plain memory) maxmem=$(qvm-prefs e2e-u17r2-plain maxmem)
restored: memory=400 maxmem=1500
[exit 0]
SCRIPT_DONE reqrefused-fix
```

</details>

Written with AI assistance.
