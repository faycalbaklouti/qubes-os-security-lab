### Qubes OS release

Qubes OS 4.3.2 (R4.3, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`); also affects `release4.3` (`d092db8b`) and `main` (`e4f81ba1`).

### Brief summary

An attacker who controls an untrusted Qubes backup archive (or compromises the paranoid-restore DisposableVM while parsing it) can point a restored qube's `default_dispvm` at any existing host disposable template not included in the backup. That crosses the `--paranoid-mode` isolation boundary between a restored qube and existing host disposable templates: under the precondition that the user restores an untrusted backup in `--paranoid-mode`, has another disposable template on the host holding sensitive files on its private volume, and later starts the restored qube, default `90-default.policy` (`qubes.VMShell * @anyvm @dispvm allow`) lets the restored qube launch a disposable from that host template without prompting and read its private volume. On bare-metal Qubes OS 4.3.2, an offline restored qube launched a disposable from a separate host disposable template and read a marker file from its private volume. Priority is `[sec:low]` because paranoid backup restore is uncommon in practice and requires those conditions together.

### Steps to reproduce

1. Create an existing host disposable template (`template_for_dispvms=True`, not the global `default_dispvm`) containing a file `/home/user/host-dvm-secret.txt` on its private volume.
2. Create an offline AppVM (`netvm=None`) with `default_dispvm` set to that host disposable template and an `/rw/config/rc.local` script that invokes `qrexec-client-vm @dispvm qubes.VMShell` to read `/home/user/host-dvm-secret.txt`.
3. Back up only the AppVM (not the host disposable template), remove the AppVM, restore it with `qvm-backup-restore --paranoid-mode`, and start the restored AppVM.

### Expected behavior

Paranoid backup restore refuses to point a restored qube's `default_dispvm` at an existing host disposable template that is not part of the restore operation, leaving `default_dispvm` at the host default (or empty if cleared).

### Actual behavior

`qubesd` accepts `admin.vm.property.Set+default_dispvm` from `@tag:backup-restore-mgmt` for any existing host disposable template. When the restored qube starts, it launches a disposable from that host template without prompting and reads `/home/user/host-dvm-secret.txt`:

```text
default_dispvm        -  e2e-u23v-priv-dvm
EXIT=0
disp8670
U23V-HOST-DVM-SECRET-9f3a7c2e
```

### Additional information

PR: QubesOS/qubes-core-admin#<NEW_PR_NUM> (carries the full three-arm bare-metal traces and unit tests).

Raw proof and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d8ffeedcf022c6cbfc348494a59d08c210700030/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md

<details><summary>Observed bare-metal Qubes OS 4.3.2 reproduction trace (stock 4.3.53)</summary>

```text
=== backup-restore-default-dispvm ARM 1 (STOCK UNMODIFIED, BARE-METAL dom0-bm) START 2026-12-14T06:37:45Z ===
HOST=dom0
BOOT_ID=2b9452b8-8c8e-474c-81a2-e988c10e27da
DOM0_KSM=0
Qubes release 4.3.2 (R4.3)
Linux dom0 6.18.64-1.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026 x86_64 GNU/Linux
total_memory           : 32658
free_memory            : 11483
xen_major              : 4
xen_minor              : 19
xen_extra              : .6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
.M.......    /var/run/qubes
c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25  /usr/lib/python3.13/site-packages/qubes/ext/backup_restore.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
global default_dispvm=default-dvm
--- 0. Installing native fc44 scrypt-1.3.3 into throwaway e2e-u23v-mgmt-tpl ---
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
scrypt-1.3.3-1.fc44                   ########################################
/usr/bin/scrypt
global management_dispvm (test)=e2e-u23v-mgmt-dvm
--- 1. Host disposable template e2e-u23v-priv-dvm (NOT in backup, NOT global default_dispvm) ---
default_dispvm        -  None
guivm                 D  dom0
netvm                 -  None
template              -  fedora-44-xfce
template_for_dispvms  -  True
BKFILE=/home/user/u23v-bk/qubes-backup-2026-12-14T063444
-rw-r--r--. 1 user user 60K Dec 14 06:34 /home/user/u23v-bk/qubes-backup-2026-12-14T063444
--- 2. Running paranoid backup restore (--paranoid-mode --auto-close via shipped RestoreInDisposableVM) ---
app: Starting restore process in a DisposableVM...
app: When operation completes, close its window manually.
qubesadmin.backup.dispvm: Restored domain e2e-u23v-src-bk was not tagged with restored-from-backup-* tag
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-u23v-src-bk...
qubesadmin.backup: Extracting data: 68.4 MiB to restore
The following VMs are included in the backup:

-----------------+-------+----------------+-------+-------+
            name |  type |       template | netvm | label |
-----------------+-------+----------------+-------+-------+
 e2e-u23v-src-bk | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
PARANOID_RESTORE_RC=0
--- 3. Post-restore properties and tags of e2e-u23v-src-bk ---
default_dispvm        -  e2e-u23v-priv-dvm
label                 -  red
netvm                 -  None
template              -  fedora-44-xfce
tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 
--- 4. Starting restored e2e-u23v-src-bk (offline netvm=None) and reading /home/user/boot-dispvm-probe.txt ---
=== /home/user/boot-dispvm-probe.txt ===
EXIT=0
disp8670
U23V-HOST-DVM-SECRET-9f3a7c2e
=== backup-restore-default-dispvm ARM 1 (STOCK UNMODIFIED) END 2026-12-14T06:38:43Z ===
```

</details>

Written with AI assistance.
