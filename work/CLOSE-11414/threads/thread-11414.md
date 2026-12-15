Fetched anonymously from the GitHub REST API at 2026-12-14T15:19:26Z.

# QubesOS/qubes-issues#11414

- url: https://github.com/QubesOS/qubes-issues/issues/11414
- title: Paranoid restore: crafted backup can point default_dispvm at an existing disposable template [sec:low]
- state: open
- author: faycalbaklouti (NONE)
- created: 2026-12-14T07:32:43Z, updated: 2026-12-14T15:17:43Z, closed: None
- labels: C: core, P: minor, needs diagnosis, pr submitted, affects-4.3
- assignees: faycalbaklouti
- comments: 1

## Body

### Qubes OS release

Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`); the same code is on `qubes-core-admin` `main`.

### Brief summary

A backup restored with `qvm-backup-restore --paranoid-mode` can give a restored qube the private data of an existing disposable template that is not part of the backup.

Security grounds: paranoid mode is for backups you don't trust. Whoever crafted the backup (or code that compromises the restore DisposableVM while it parses the backup) decides which properties the restore DisposableVM sets on the restored qubes. `85-admin-backup-restore.policy` lets it set `default_dispvm`, and qubesd accepts any existing disposable template there. When the user later starts the restored qube, `qubes.VMShell * @anyvm @dispvm allow` in `90-default.policy` lets it start a disposable of that template without a prompt and read the template's private volume. Any qube can already use the global default disposable template, so only the other disposable templates are exposed. Paranoid restore is rarely used and all of this has to come together, so this is minor.

### Steps to reproduce

1. Create a disposable template that is not the global `default_dispvm`, and put a file in its `/home/user`.
2. In a qube without network, set `default_dispvm` to that template and add an `/rw/config/rc.local` that runs `qrexec-client-vm @dispvm qubes.VMShell` to read the file. Back up only this qube, then remove it.
3. Restore the backup with `qvm-backup-restore --paranoid-mode` and start the restored qube.

### Expected behavior

A restored qube's `default_dispvm` can only name a disposable template restored from the same backup; otherwise it stays at the default.

### Actual behavior

The restored qube keeps `default_dispvm` pointing at the existing template, starts a disposable of it at boot and reads the file. From a bare-metal 4.3.2 run:

```text
default_dispvm        -  e2e-u23v-priv-dvm
EXIT=0
disp8670
U23V-HOST-DVM-SECRET-9f3a7c2e
```

### Additional information

Fix with stock, patched and reverted runs on bare metal: QubesOS/qubes-core-admin#1033

Proof folder with all logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a909faa89b21127c2e16b6ed7f483a15e2a9ebfe/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md

<details><summary>Stock 4.3.53: paranoid restore and start of the restored qube (verbatim; lab host names removed)</summary>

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


## Comments (1)

### marmarek (MEMBER), 2026-12-14T10:59:31Z (edited 2026-12-14T10:59:31Z)

https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602

> ### Expected behavior
> 
> A restored qube's `default_dispvm` can only name a disposable template restored from the same backup; otherwise it stays at the default.

Is it really?

@HW42 do you have some opinion on this? I'd say currently it works as intended.

## Timeline (11 events)

- 2026-12-14T07:32:44Z | issue_type_added | faycalbaklouti | {"id": 1230562, "name": "Bug", "color": "red"}
- 2026-12-14T07:32:44Z | labeled | faycalbaklouti | P: minor
- 2026-12-14T07:35:48Z | cross-referenced | faycalbaklouti | from https://github.com/QubesOS/qubes-core-admin/pull/1033 (open, faycalbaklouti) ext/backup_restore: restrict restored default_dispvm [sec:low]
- 2026-12-14T10:59:31Z | commented | marmarek | https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602 
- 2026-12-14T10:59:33Z | mentioned | HW42 | 
- 2026-12-14T10:59:33Z | subscribed | HW42 | 
- 2026-12-14T15:17:29Z | assigned | andrewdavidwong | faycalbaklouti
- 2026-12-14T15:17:43Z | labeled | andrewdavidwong | C: core
- 2026-12-14T15:17:43Z | labeled | andrewdavidwong | needs diagnosis
- 2026-12-14T15:17:43Z | labeled | andrewdavidwong | pr submitted
- 2026-12-14T15:17:43Z | labeled | andrewdavidwong | affects-4.3
