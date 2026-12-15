A paranoid mode restore restores nothing when a qube's template is missing from both the backup and the system. `--ignore-missing` and `--skip-broken` don't help. The restore prints "Failed to access 'default_template' property", or names `default_dispvm` for a named disposable.

To find a replacement, the restore disposable reads the global default before it looks at either option, and the policy denies that read. The two new rules allow reading `default_template` and `default_dispvm` on dom0. The disposable can already list every qube, so these reads only tell it which ones, if any, are the defaults.

With the `default_dispvm` rule, the restore no longer stops when a named disposable's disposable template is missing. It still doesn't restore that named disposable: `--skip-broken` skips it, and with `--ignore-missing` the policy refuses to create it. The rest of the backup is restored.

I tested the two rules on Qubes OS 4.3.2 in a virtual machine, with `qubes-core-dom0` 4.3.53 stock, rebuilt with the two rules, and stock again. With the rules, `--ignore-missing` put the qube with the missing template on the default template, and `--skip-broken` left it out and restored the rest. Stock failed with the reported error. Restores that need no replacement worked with both packages, and so did a normal restore in dom0. The policy still denied reads of `default_netvm` and `clockvm` from a qube tagged like the restore disposable. The new integration test, which also compares the restored private volume, passed with the rules and failed in both stock runs. It adds one paranoid restore per tested template. The test covers the missing template, and I checked the missing disposable template only in the live runs. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md) has the logs of every run.

Qubes OS 4.3 is affected. The policy commit cherry-picks cleanly onto `release4.3`, but the test commit doesn't, because the test helper there can't pass options on to the restore.

<details><summary>Before: stock qubes-core-dom0 4.3.53 (probe calls, the two restores of bk-m1, two regression checks)</summary>

Raw log: [live/02-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/live/02-stock.log)

In these logs the `run` helper prints each command without its quotes: the `grep` pattern is quoted in [scripts/26-cases.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/scripts/26-cases.sh). The probe lines print `qrexec-client-vm exit` after a bare `echo`, so that number is always 0 and says nothing about the call. The response and the policy daemon's journal lines show which calls were refused. The same holds in the After and "Stock package again" folds, and for the `grep` in the named disposable fold ([scripts/26-dispvm-cases.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/scripts/26-dispvm-cases.sh)).

```
=== RUN: stock (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T15:57:00Z $ grep -n -E admin.property.Get|Allow checking /etc/qubes/policy.d/85-admin-backup-restore.policy
9:## Allow checking some basic info about all the VMs, to propose conflicts resolution
### exit=0
--- Probe: the calls, made from a qube tagged like the restore disposable ---
### 2026-12-14T15:57:03Z $ qvm-tags probe add backup-restore-mgmt
### exit=0
### 2026-12-14T15:57:03Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_template </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:04Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_dispvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:05Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:05Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+clockvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:06Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+provides_network </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
0 default=True type=bool False
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:07Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:08Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.notes.Get </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T15:57:09Z $ qvm-tags probe del backup-restore-mgmt
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 15:57:02' | grep denied
2026-12-14T15:57:04+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_template: probe -> dom0: denied: no matching rule found
2026-12-14T15:57:05+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_dispvm: probe -> dom0: denied: no matching rule found
2026-12-14T15:57:05+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_netvm: probe -> dom0: denied: no matching rule found
2026-12-14T15:57:06+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+clockvm: probe -> dom0: denied: no matching rule found
2026-12-14T15:57:08+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.property.Get+netvm: probe -> backup-store: denied: no matching rule found
2026-12-14T15:57:09+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.notes.Get: probe -> backup-store: denied: no matching rule found
### denied lines: 6
### policy daemon errors since the probe started:
2026-12-14T15:57:04+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14T15:57:05+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14T15:57:05+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14T15:57:06+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14T15:57:08+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14T15:57:09+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
### (end)
--- Case 1: backup bk-m1 (app qube with a missing template), --ignore-missing ---
### 2026-12-14T15:57:13Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 15:57:14,186 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/02-stock.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 15:58:56,571 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/02-stock.log)
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 15:57:10' | grep denied
2026-12-14T15:59:18+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
--- Case 2: backup bk-m1, --skip-broken ---
### 2026-12-14T15:59:27Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --skip-broken -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 15:59:28,138 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/02-stock.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 16:02:09,952 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/02-stock.log)
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 15:59:25' | grep denied
2026-12-14T16:02:22+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
(cases 3 and 4 are not shown here: the named disposable on a system without a default disposable template; the fold "Named disposable with a missing disposable template, on a system that has a default one" has it on a system with one, and the full log has all cases)
--- Keep 1: backup bk-k (every template exists), paranoid mode ---
### 2026-12-14T16:13:58Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close -d backup-store --passphrase-file /root/proof/pass /home/user/bk-k/qubes-backup-2026-12-14T155509
2026-12-14 16:13:58,503 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:18:43,807 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 16:16:12,551 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(17 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:16:33,041 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
(11 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:18:31,945 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/02-stock.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:13:56' | grep denied
### denied lines: 0
### 2026-12-14T16:18:49Z $ qvm-remove -f keep
### exit=0
--- Keep 2: backup bk-m1, normal restore in dom0 with --ignore-missing ---
### 2026-12-14T16:19:44Z $ timeout 1500 qvm-backup-restore --verbose --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 16:19:44,671 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:19:53,521 [MainProcess restore.restore_info_verify:1702] qubesadmin.backup: vm=mail orig_template=oldtpl -> default_template=fedora-44-xfce
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:19:53,522 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
2026-12-14 16:19:57,110 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring mail...
(4 lines of the restore client's verbose log cut; full log: live/02-stock.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
 mail | AppVM | oldtpl |     - |   red | <-- Template change to 'fedora-44-xfce'
(16 lines of the restore client's verbose log cut; full log: live/02-stock.log)
2026-12-14 16:20:28,804 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/02-stock.log)
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
mail|AppVM|Halted|fedora-44-xfce
### 2026-12-14T16:20:29Z $ qvm-prefs mail template
fedora-44-xfce
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:19:40' | grep denied
### denied lines: 0
### 2026-12-14T16:20:30Z $ qvm-remove -f mail
### exit=0
### 2026-12-14T16:20:49Z $ qvm-remove -f keep
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
=== stock done 2026-12-14T16:21:20Z ===
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 rebuilt with the two rules (package swap, the same steps, swap back)</summary>

Raw log: [live/03-rebuilt.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/live/03-rebuilt.log)

```
=== INSTALL THE REBUILT PACKAGE ===
### 2026-12-14T16:21:37Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.pr1026.fc41  ########################################
qubes-core-dom0-4.3.53-1.fc41         ########################################
### exit=0
### 2026-12-14T16:21:50Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch
### exit=0
### 2026-12-14T16:21:50Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T16:21:57Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T16:21:57Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
586fca65399dbe4e5f65f4adf69f4897d80661a81299ca32cac46b5c5e7404af  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T16:21:57Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### identity 2026-12-14T16:21:57Z
### 2026-12-14T16:21:57Z $ hostname
dom0
### exit=0
### 2026-12-14T16:21:57Z $ cat /proc/sys/kernel/random/boot_id
bc0c5942-3438-4f30-a797-90a308f0e0b7
### exit=0
### 2026-12-14T16:21:57Z $ rpm -q qubes-core-dom0 qubes-core-admin-client xen-hypervisor
qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen-hypervisor-4.19.6-7.fc41.x86_64
### exit=0
(1 check of the test system cut; full log: live/03-rebuilt.log)
### 2026-12-14T16:21:58Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
586fca65399dbe4e5f65f4adf69f4897d80661a81299ca32cac46b5c5e7404af  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
=== RUN: patched (qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch) ===
### 2026-12-14T16:21:58Z $ grep -n -E admin.property.Get|Allow checking /etc/qubes/policy.d/85-admin-backup-restore.policy
9:## Allow checking some basic info about all the VMs, to propose conflicts resolution
13:## Allow checking the default templates, to replace missing ones
14:admin.property.Get     +default_template       @tag:backup-restore-mgmt dom0                 allow target=dom0
15:admin.property.Get     +default_dispvm         @tag:backup-restore-mgmt dom0                 allow target=dom0
### exit=0
--- Probe: the calls, made from a qube tagged like the restore disposable ---
### 2026-12-14T16:22:00Z $ qvm-tags probe add backup-restore-mgmt
### exit=0
### 2026-12-14T16:22:00Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_template </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
0 default=False type=vm fedora-44-xfce
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:02Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_dispvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
0 default=True type=vm 
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:03Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:04Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+clockvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:05Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+provides_network </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
0 default=True type=bool False
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:06Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:06Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.notes.Get </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:22:07Z $ qvm-tags probe del backup-restore-mgmt
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:21:59' | grep denied
2026-12-14T16:22:03+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_netvm: probe -> dom0: denied: no matching rule found
2026-12-14T16:22:04+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+clockvm: probe -> dom0: denied: no matching rule found
2026-12-14T16:22:06+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.property.Get+netvm: probe -> backup-store: denied: no matching rule found
2026-12-14T16:22:07+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.notes.Get: probe -> backup-store: denied: no matching rule found
### denied lines: 4
### policy daemon errors since the probe started:
2026-12-14T16:22:03+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14T16:22:04+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14T16:22:06+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14T16:22:07+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
### (end)
--- Case 1: backup bk-m1 (app qube with a missing template), --ignore-missing ---
### 2026-12-14T16:22:13Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 16:22:14,074 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:28:34,813 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 16:28:35,143 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain mail was not tagged with restored-from-backup-* tag
2026-12-14 16:24:03,371 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:24:15,171 [MainProcess restore.restore_info_verify:1702] qubesadmin.backup: vm=mail orig_template=oldtpl -> default_template=fedora-44-xfce
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:24:15,172 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
2026-12-14 16:24:24,979 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring mail...
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
 mail | AppVM | oldtpl |     - |   red | <-- Template change to 'fedora-44-xfce'
(16 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:28:24,268 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
mail|AppVM|Halted|fedora-44-xfce
### 2026-12-14T16:28:39Z $ qvm-prefs mail template
fedora-44-xfce
### exit=0
### 2026-12-14T16:28:39Z $ timeout 900 qvm-run -p --no-gui mail cat /home/user/marker.txt
work-data
### exit=0
### 2026-12-14T16:29:52Z $ qvm-shutdown --wait --timeout 180 mail
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:22:09' | grep denied
### denied lines: 0
### 2026-12-14T16:30:50Z $ qvm-remove -f mail
### exit=0
### 2026-12-14T16:31:23Z $ qvm-remove -f keep
### exit=0
--- Case 2: backup bk-m1, --skip-broken ---
### 2026-12-14T16:32:00Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --skip-broken -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 16:32:00,983 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:35:55,158 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 16:33:50,364 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(18 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:34:02,797 [MainProcess qvm_backup_restore.handle_broken:162] app: *** One or more TemplateVMs are missing on the host! ***
2026-12-14 16:34:02,797 [MainProcess qvm_backup_restore.handle_broken:169] app: Skipping broken entries: VMs that depend on missing TemplateVMs will NOT be restored.
(2 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:34:02,844 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
 mail | AppVM | oldtpl |     - |   red | <-- No matching template on the host or in the backup found!
(11 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:35:38,762 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:31:58' | grep denied
### denied lines: 0
### 2026-12-14T16:36:01Z $ qvm-remove -f keep
### exit=0
(cases 3 and 4 are not shown here: the named disposable on a system without a default disposable template; the fold "Named disposable with a missing disposable template, on a system that has a default one" has it on a system with one, and the full log has all cases)
--- Keep 1: backup bk-k (every template exists), paranoid mode ---
### 2026-12-14T16:44:19Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close -d backup-store --passphrase-file /root/proof/pass /home/user/bk-k/qubes-backup-2026-12-14T155509
2026-12-14 16:44:19,877 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:46:15,890 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 16:45:13,680 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(17 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:45:26,418 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
(11 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:46:12,039 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:44:17' | grep denied
### denied lines: 0
### 2026-12-14T16:46:17Z $ qvm-remove -f keep
### exit=0
--- Keep 2: backup bk-m1, normal restore in dom0 with --ignore-missing ---
### 2026-12-14T16:46:27Z $ timeout 1500 qvm-backup-restore --verbose --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 16:46:27,887 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:46:37,170 [MainProcess restore.restore_info_verify:1702] qubesadmin.backup: vm=mail orig_template=oldtpl -> default_template=fedora-44-xfce
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:46:37,170 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
2026-12-14 16:46:39,146 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring mail...
(4 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
The following VMs are included in the backup:
--------------+-------+----------------+-------+-------+
         name |  type |       template | netvm | label |
--------------+-------+----------------+-------+-------+
 keep | AppVM | fedora-44-xfce |     - |   red |
 mail | AppVM | oldtpl |     - |   red | <-- Template change to 'fedora-44-xfce'
(16 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
2026-12-14 16:47:06,234 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live/03-rebuilt.log)
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
mail|AppVM|Halted|fedora-44-xfce
### 2026-12-14T16:47:07Z $ qvm-prefs mail template
fedora-44-xfce
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:46:25' | grep denied
### denied lines: 0
### 2026-12-14T16:47:08Z $ qvm-remove -f mail
### exit=0
### 2026-12-14T16:47:17Z $ qvm-remove -f keep
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
=== patched done 2026-12-14T16:47:27Z ===
=== PUT THE STOCK PACKAGE BACK ===
### 2026-12-14T16:47:27Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
qubes-core-dom0-4.3.53-1.pr1026.fc41  ########################################
### exit=0
### 2026-12-14T16:47:33Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
### exit=0
### 2026-12-14T16:47:33Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T16:47:39Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T16:47:39Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T16:47:39Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### 2026-12-14T16:47:39Z $ rpm -V qubes-core-dom0
.M.......    /var/run/qubes
### exit=1
(7 lines of test-system bookkeeping cut; full log: live/03-rebuilt.log)
```

</details>

<details><summary>Stock package again</summary>

Raw log: [live/04-stock-again.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/live/04-stock-again.log)

```
=== RUN: stock-again (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T16:47:40Z $ grep -n -E admin.property.Get|Allow checking /etc/qubes/policy.d/85-admin-backup-restore.policy
9:## Allow checking some basic info about all the VMs, to propose conflicts resolution
### exit=0
--- Probe: the calls, made from a qube tagged like the restore disposable ---
### 2026-12-14T16:47:42Z $ qvm-tags probe add backup-restore-mgmt
### exit=0
### 2026-12-14T16:47:42Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_template </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:44Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_dispvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:46Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+default_netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:46Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm dom0 admin.property.Get+clockvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:47Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+provides_network </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
0 default=True type=bool False
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:47Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.property.Get+netvm </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:48Z $ timeout 120 qvm-run -p --no-gui probe qrexec-client-vm backup-store admin.vm.notes.Get </dev/null | tr '\0' ' '; echo; echo qrexec-client-vm exit ${PIPESTATUS[0]}
Request refused
qrexec-client-vm exit 0
### exit=0
### 2026-12-14T16:47:48Z $ qvm-tags probe del backup-restore-mgmt
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:47:41' | grep denied
2026-12-14T16:47:44+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_template: probe -> dom0: denied: no matching rule found
2026-12-14T16:47:46+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_dispvm: probe -> dom0: denied: no matching rule found
2026-12-14T16:47:46+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_netvm: probe -> dom0: denied: no matching rule found
2026-12-14T16:47:47+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+clockvm: probe -> dom0: denied: no matching rule found
2026-12-14T16:47:48+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.property.Get+netvm: probe -> backup-store: denied: no matching rule found
2026-12-14T16:47:48+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.vm.notes.Get: probe -> backup-store: denied: no matching rule found
### denied lines: 6
### policy daemon errors since the probe started:
2026-12-14T16:47:44+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
2026-12-14T16:47:46+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
2026-12-14T16:47:46+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
2026-12-14T16:47:47+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
2026-12-14T16:47:48+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
2026-12-14T16:47:48+00:00 dom0 qrexec-policy-daemon[2819]: error calling qrexec-policy-agent in dom0
(4 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
### (end)
--- Case 1: backup bk-m1 (app qube with a missing template), --ignore-missing ---
### 2026-12-14T16:47:52Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
2026-12-14 16:47:52,565 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 16:49:56,979 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live/04-stock-again.log)
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 16:47:50' | grep denied
2026-12-14T16:50:11+00:00 dom0 qrexec-policy-daemon[2819]: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
office-dvm|AppVM|Halted|fedora-44-xfce
plain|AppVM|Halted|fedora-44-xfce
probe|AppVM|Running|fedora-44-xfce
=== stock-again done 2026-12-14T16:50:20Z ===
```

</details>

<details><summary>Named disposable with a missing disposable template, on a system that has a default one: stock, rebuilt, stock again</summary>

Raw logs: [live-dispvm/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/live-dispvm)

```
=== RUN: stock (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T20:05:39Z $ qubes-prefs default_dispvm
default-dvm
### exit=0
### 2026-12-14T20:05:39Z $ grep -n -E admin.property.Get|DispVM /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=1
--- Case D1: backup bk-m2 (named disposable with a missing disposable template), --ignore-missing ---
### 2026-12-14T20:05:43Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:05:43,230 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live-dispvm/02-stock.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 20:06:49,954 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live-dispvm/02-stock.log)
qvm-backup-restore: error: Failed to access 'default_dispvm' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:05:40' | grep denied
2026-12-14T20:07:18+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.property.Get+default_dispvm: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
--- Case D2: backup bk-m2, --skip-broken ---
### 2026-12-14T20:07:25Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --skip-broken -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:07:25,957 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live-dispvm/02-stock.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 20:08:22,613 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live-dispvm/02-stock.log)
qvm-backup-restore: error: Failed to access 'default_dispvm' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:07:24' | grep denied
2026-12-14T20:08:47+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.property.Get+default_dispvm: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
=== stock done 2026-12-14T20:08:51Z ===
=== RUN: rebuilt (qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch) ===
### 2026-12-14T20:09:07Z $ qubes-prefs default_dispvm
default-dvm
### exit=0
### 2026-12-14T20:09:07Z $ grep -n -E admin.property.Get|DispVM /etc/qubes/policy.d/85-admin-backup-restore.policy
14:admin.property.Get     +default_template       @tag:backup-restore-mgmt dom0                 allow target=dom0
15:admin.property.Get     +default_dispvm         @tag:backup-restore-mgmt dom0                 allow target=dom0
### exit=0
--- Case D1: backup bk-m2 (named disposable with a missing disposable template), --ignore-missing ---
### 2026-12-14T20:09:12Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:09:12,192 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:12:41,127 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 20:10:17,971 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:10:42,792 [MainProcess restore.restore_info_verify:1702] qubesadmin.backup: vm=scan orig_template=olddvm -> default_template=default-dvm
(4 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:10:42,912 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
2026-12-14 20:10:44,899 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring scan...
2026-12-14 20:10:44,965 [MainProcess restore._restore_vms_metadata:2103] qubesadmin.backup: Error restoring VM scan, skipping: Service call error: Request refused
(4 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
The following VMs are included in the backup:
--------------+--------+----------------+-----------+-------+
         name |   type |       template |     netvm | label |
--------------+--------+----------------+-----------+-------+
 keep |  AppVM | fedora-44-xfce |         - |   red |
 scan | DispVM | olddvm | (default) |   red | <-- Template change to 'default-dvm'
(11 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:12:36,073 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
### 2026-12-14T20:12:42Z $ qvm-prefs keep template
fedora-44-xfce
### exit=0
### 2026-12-14T20:12:42Z $ timeout 900 qvm-run -p --no-gui keep cat /home/user/marker.txt
keep-data
### exit=0
### 2026-12-14T20:13:28Z $ qvm-shutdown --wait --timeout 180 keep
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:09:08' | grep denied
2026-12-14T20:10:46+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.vm.Create.DispVM+default-dvm: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
### 2026-12-14T20:13:35Z $ qvm-remove -f keep
### exit=0
--- Case D2: backup bk-m2, --skip-broken ---
### 2026-12-14T20:13:44Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --skip-broken -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:13:45,027 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:17:07,382 [MainProcess dispvm.finalize_tags:254] qubesadmin.backup.dispvm: Restored domain keep was not tagged with restored-from-backup-* tag
2026-12-14 20:14:46,512 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(18 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:15:14,403 [MainProcess qvm_backup_restore.handle_broken:162] app: *** One or more TemplateVMs are missing on the host! ***
2026-12-14 20:15:14,403 [MainProcess qvm_backup_restore.handle_broken:169] app: Skipping broken entries: VMs that depend on missing TemplateVMs will NOT be restored.
(2 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:15:14,614 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
(4 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
The following VMs are included in the backup:
--------------+--------+----------------+-----------+-------+
         name |   type |       template |     netvm | label |
--------------+--------+----------------+-----------+-------+
 keep |  AppVM | fedora-44-xfce |         - |   red |
 scan | DispVM | olddvm | (default) |   red | <-- No matching template on the host or in the backup found!
(11 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
2026-12-14 20:17:02,809 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
(1 lines of the restore client's verbose log cut; full log: live-dispvm/03-rebuilt.log)
exit code: 0
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
keep|AppVM|Halted|fedora-44-xfce
### 2026-12-14T20:17:08Z $ qvm-prefs keep template
fedora-44-xfce
### exit=0
### 2026-12-14T20:17:08Z $ timeout 900 qvm-run -p --no-gui keep cat /home/user/marker.txt
keep-data
### exit=0
### 2026-12-14T20:17:52Z $ qvm-shutdown --wait --timeout 180 keep
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:13:41' | grep denied
### denied lines: 0
### 2026-12-14T20:17:59Z $ qvm-remove -f keep
### exit=0
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
=== rebuilt done 2026-12-14T20:18:04Z ===
=== RUN: stock-again (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T20:27:14Z $ qubes-prefs default_dispvm
default-dvm
### exit=0
### 2026-12-14T20:27:14Z $ grep -n -E admin.property.Get|DispVM /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=1
--- Case D1: backup bk-m2 (named disposable with a missing disposable template), --ignore-missing ---
### 2026-12-14T20:27:59Z $ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:27:59,296 [MainProcess dispvm.run:284] app: Starting restore process in a DisposableVM...
(2 lines of the restore client's verbose log cut; full log: live-dispvm/04-stock-again.log)
qvm-backup-restore: error: qvm-backup-restore failed with 1
2026-12-14 20:28:59,433 [MainProcess qvm_backup_restore.main:268] app: Checking backup content...
(16 lines of the restore client's verbose log cut; full log: live-dispvm/04-stock-again.log)
qvm-backup-restore: error: Failed to access 'default_dispvm' property
exit code: 1
### exit=1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:27:15' | grep denied
2026-12-14T20:29:21+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.property.Get+default_dispvm: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
### $ qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE | grep '^<prefix of this run>'
backup-store|AppVM|Running|fedora-44-xfce
=== stock-again done 2026-12-14T20:29:26Z ===
```

</details>

<details><summary>Integration test test_020_restore_missing_template: stock, rebuilt, stock again</summary>

Raw logs: [integ/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/integ)

```
=== INTEGRATION TEST, RUN: r2-stock (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T19:58:02Z $ grep -c admin.property.Get /etc/qubes/policy.d/85-admin-backup-restore.policy
0
### exit=1
### 2026-12-14T19:58:04Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T19:58:04Z $ env HOME=/root QUBES_TEST_TEMPLATES=fedora-44-xfce timeout 2700 python3 /root/proof/run_integ.py fedora-44-xfce test_020_restore_missing_template
backupdispvm_rev/TC_10_RestoreInDispVM_fedora-44-xfce/test_020_restore_missing_template ... FAIL
======================================================================
FAIL: backupdispvm_rev/TC_10_RestoreInDispVM_fedora-44-xfce/test_020_restore_missing_template
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/root/proof/tests/backupdispvm_rev.py", line 106, in restore_backup
    backup_log = self.loop.run_until_complete(
        asyncio.to_thread(restore_in_dispvm.run)
    )
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/threads.py", line 25, in to_thread
    return await loop.run_in_executor(None, func_call)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/concurrent/futures/thread.py", line 59, in run
    result = self.fn(*self.args, **self.kwargs)
  File "/usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py", line 337, in run
    raise qubesadmin.exc.BackupRestoreError(
        'qvm-backup-restore failed with {}'.format(exit_code),
        backup_log=backup_log)
qubesadmin.exc.BackupRestoreError: qvm-backup-restore failed with 1
During handling of the above exception, another exception occurred:
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backupdispvm_rev.py", line 184, in test_020_restore_missing_template
    self.restore_backup(
    ~~~~~~~~~~~~~~~~~~~^
        source="dd if=/var/tmp/backup-test",
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        appvm=self.backupvm.name,
        ^^^^^^^^^^^^^^^^^^^^^^^^^
        options={"ignore_missing": True},
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/root/proof/tests/backupdispvm_rev.py", line 110, in restore_backup
    self.fail(str(e) + " backup log: " + e.backup_log.decode())
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: qvm-backup-restore failed with 1 backup log: app: Checking backup content...
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
----------------------------------------------------------------------
Ran 1 test in 283.410s
FAILED (failures=1)
### exit=1
### 2026-12-14T20:02:48Z $ systemctl start qubesd
### exit=0
### 2026-12-14T20:02:54Z $ systemctl is-active qubesd
active
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 19:58:03' | grep denied
2026-12-14T20:02:40+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
--- leftovers:
=== integration test, r2-stock, done 2026-12-14T20:02:55Z ===
=== INTEGRATION TEST, RUN: r2-rebuilt (qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch) ===
### 2026-12-14T20:18:10Z $ grep -c admin.property.Get /etc/qubes/policy.d/85-admin-backup-restore.policy
2
### exit=0
### 2026-12-14T20:18:12Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T20:18:13Z $ env HOME=/root QUBES_TEST_TEMPLATES=fedora-44-xfce timeout 2700 python3 /root/proof/run_integ.py fedora-44-xfce test_020_restore_missing_template
backupdispvm_rev/TC_10_RestoreInDispVM_fedora-44-xfce/test_020_restore_missing_template ... ok
----------------------------------------------------------------------
Ran 1 test in 311.324s
OK
### exit=0
### 2026-12-14T20:23:24Z $ systemctl start qubesd
### exit=0
### 2026-12-14T20:23:31Z $ systemctl is-active qubesd
active
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:18:11' | grep denied
### denied lines: 0
--- leftovers:
=== integration test, r2-rebuilt, done 2026-12-14T20:23:31Z ===
=== INTEGRATION TEST, RUN: r2-stock-again (qubes-core-dom0-4.3.53-1.fc41.noarch) ===
### 2026-12-14T20:23:42Z $ grep -c admin.property.Get /etc/qubes/policy.d/85-admin-backup-restore.policy
0
### exit=1
### 2026-12-14T20:23:44Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T20:23:44Z $ env HOME=/root QUBES_TEST_TEMPLATES=fedora-44-xfce timeout 2700 python3 /root/proof/run_integ.py fedora-44-xfce test_020_restore_missing_template
backupdispvm_rev/TC_10_RestoreInDispVM_fedora-44-xfce/test_020_restore_missing_template ... FAIL
======================================================================
FAIL: backupdispvm_rev/TC_10_RestoreInDispVM_fedora-44-xfce/test_020_restore_missing_template
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/root/proof/tests/backupdispvm_rev.py", line 106, in restore_backup
    backup_log = self.loop.run_until_complete(
        asyncio.to_thread(restore_in_dispvm.run)
    )
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/threads.py", line 25, in to_thread
    return await loop.run_in_executor(None, func_call)
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/concurrent/futures/thread.py", line 59, in run
    result = self.fn(*self.args, **self.kwargs)
  File "/usr/lib/python3.13/site-packages/qubesadmin/backup/dispvm.py", line 337, in run
    raise qubesadmin.exc.BackupRestoreError(
        'qvm-backup-restore failed with {}'.format(exit_code),
        backup_log=backup_log)
qubesadmin.exc.BackupRestoreError: qvm-backup-restore failed with 1
During handling of the above exception, another exception occurred:
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backupdispvm_rev.py", line 184, in test_020_restore_missing_template
    self.restore_backup(
    ~~~~~~~~~~~~~~~~~~~^
        source="dd if=/var/tmp/backup-test",
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        appvm=self.backupvm.name,
        ^^^^^^^^^^^^^^^^^^^^^^^^^
        options={"ignore_missing": True},
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/root/proof/tests/backupdispvm_rev.py", line 110, in restore_backup
    self.fail(str(e) + " backup log: " + e.backup_log.decode())
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: qvm-backup-restore failed with 1 backup log: app: Checking backup content...
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
----------------------------------------------------------------------
Ran 1 test in 202.534s
FAILED (failures=1)
### exit=1
### 2026-12-14T20:27:07Z $ systemctl start qubesd
### exit=0
### 2026-12-14T20:27:13Z $ systemctl is-active qubesd
active
### exit=0
### $ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:23:43' | grep denied
2026-12-14T20:27:01+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.property.Get+default_template: disp-backup-restore -> dom0: denied: no matching rule found
### denied lines: 1
--- leftovers:
=== integration test, r2-stock-again, done 2026-12-14T20:27:14Z ===
```

</details>

<details><summary>black, pylint, mypy and four unit test modules in a Fedora 41 container, on main, on the policy commit alone and on both commits</summary>

Raw logs: [unit/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/unit)

```
### 2026-12-14T18:10:51Z main: commit a9419362d5b9acfb72f855c8037f8d7323180505 tree 34616caaf50120896f5007a10897cebe09fd6af0
### black -l80 --check --extend-exclude artifacts/ qubes  (python -m black, 26.12.0 (compiled: yes))
All done! ✨ 🍰 ✨
134 files would be left unchanged.
### black exit 0
### python3 -m pylint qubes  (pylint 4.2.0)
Your code has been rated at 10.00/10
### pylint exit 0
### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  (mypy 1.16.0 (compiled: no))
Success: no issues found in 63 source files
### mypy exit 0
### ./run-tests qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py
losetup: /tmp/tmp.DRWEjcE781: failed to set up loop device: No such file or directory
328 passed, 5 skipped, 1 warning in 40.28s
### run-tests exit 0 2026-12-14T18:12:09Z
### 2026-12-14T20:48:07Z revision of #1026, policy commit alone: commit e0c455bb398be2dcefce10898c96d858370e5d21 tree 956c7c5b26a01b8523f1c8c4ad4d2b395da75115
### black -l80 --check --extend-exclude artifacts/ qubes  (python -m black, 26.12.0 (compiled: yes))
All done! ✨ 🍰 ✨
134 files would be left unchanged.
### black exit 0
### python3 -m pylint qubes  (pylint 4.2.0)
Your code has been rated at 10.00/10
### pylint exit 0
### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  (mypy 1.16.0 (compiled: no))
Success: no issues found in 63 source files
### mypy exit 0
### ./run-tests qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py
losetup: /tmp/tmp.HEEAPW6Wgn: failed to set up loop device: No such file or directory
328 passed, 5 skipped, 1 warning in 39.43s
### run-tests exit 0 2026-12-14T20:49:23Z
### 2026-12-14T20:00:59Z revision of #1026: commit 40d5aff1c14356ac15a8e92f1452461f0cebbae9 tree 5adf741151a9fb1be858a96f92f698c48936e01a
### black -l80 --check --extend-exclude artifacts/ qubes  (python -m black, 26.12.0 (compiled: yes))
All done! ✨ 🍰 ✨
134 files would be left unchanged.
### black exit 0
### python3 -m pylint qubes  (pylint 4.2.0)
Your code has been rated at 10.00/10
### pylint exit 0
### mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes  (mypy 1.16.0 (compiled: no))
Success: no issues found in 63 source files
### mypy exit 0
### ./run-tests qubes/tests/api_admin.py qubes/tests/ext_admin.py qubes/tests/ext_gui.py qubes/tests/backup.py
losetup: /tmp/tmp.gLE1rNaNdt: failed to set up loop device: No such file or directory
328 passed, 5 skipped, 1 warning in 37.77s
### run-tests exit 0 2026-12-14T20:02:14Z
```

</details>

Fixes QubesOS/qubes-issues#8481

Models used: patch by Claude Opus 5.5 and Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5. Claude Opus 5.5 also verified the first version, whose review isn't recorded and whose text was by Gemini 4 Carbon and an unknown model.

Written with AI assistance.
