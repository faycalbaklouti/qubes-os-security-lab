Prevent `qvm-backup-restore --paranoid-mode` from setting a restored qube's `default_dispvm` to an existing host disposable template outside the backup.

Security grounds: an attacker who controls an untrusted Qubes backup archive (or compromises the paranoid-restore DisposableVM while parsing it) crosses the `--paranoid-mode` isolation boundary into existing host disposable templates. Under the precondition that the user restores an untrusted backup in `--paranoid-mode`, has another host disposable template holding sensitive files on its private volume, and later starts the restored qube, default `90-default.policy` (`qubes.VMShell * @anyvm @dispvm allow`) lets the offline restored qube launch a disposable from that host template without prompting and read its private volume. On bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, KSM off), an offline restored qube launched `disp8670` from an existing host disposable template and read a marker file from its private volume; with this patch, `qubesd` refused setting `default_dispvm` and the restored qube stayed on the host default (`default-dvm`), where the marker was absent. Priority is `[sec:low]` because paranoid backup restore is uncommon in practice and requires those conditions together.

`85-admin-backup-restore.policy` allows `@tag:backup-restore-mgmt` to call `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`, and `qubes/ext/backup_restore.py` currently checks only `domain-pre-start`. This change adds an `admin-permission:admin.vm.property.Set` handler in `BackupRestoreExtension` that allows a caller tagged `backup-restore-mgmt` to set `default_dispvm` only to empty (`None`) or to a target carrying `backup-restore-in-progress` (restored in the same operation). Unknown domain names pass through to `VMProperty.__set__` (`QubesPropertyValueError`), and callers without `backup-restore-mgmt` (including normal non-paranoid dom0 restores) are unaffected.

Fixes QubesOS/qubes-issues#<NEW_ISSUE_NUM>

### Tested

Verified with three-arm live runs on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, Xen 4.19.6, KSM off, global `default_dispvm=default-dvm`) and three-arm unit tests on `main` (`e4f81ba1`; cherry-picks cleanly onto `release4.3` `d092db8b`). Full proof and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d8ffeedcf022c6cbfc348494a59d08c210700030/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md

| Arm | `qubes/ext/backup_restore.py` | Paranoid restore | Restored `default_dispvm` | Booting offline restored qube (`@dispvm` `qubes.VMShell`) |
|---|---|---|---|---|
| 1. Baseline (stock) | stock `4.3.53` (`c02ffb93...`) | exit `0`, no property error | `e2e-u23v-priv-dvm` (`-`) | `EXIT=0`, `disp8670` read `U23V-HOST-DVM-SECRET-9f3a7c2e` |
| 2. Patched | commit `2aed63d5` (`6af925ac...`) | exit `0`, `Failed to access 'default_dispvm' property` | `default-dvm` (`D`) | `EXIT=1`, `disp1695` got `No such file or directory` |
| 3. Reverted (stock) | stock restored (`c02ffb93...`) | exit `0`, no property error | `e2e-u23v-priv-dvm` (`-`) | `EXIT=0`, `disp7716` read `U23V-HOST-DVM-SECRET-9f3a7c2e` |

Decisive lines from Arm 1 (stock) vs Arm 2 (patched):

```text
# Arm 1 (stock):
default_dispvm        -  e2e-u23v-priv-dvm
EXIT=0
disp8670
U23V-HOST-DVM-SECRET-9f3a7c2e

# Arm 2 (patched):
qubesadmin.backup: Error setting e2e-u23v-src-bk.default_dispvm to e2e-u23v-priv-dvm: Failed to access 'default_dispvm' property
default_dispvm        D  default-dvm
EXIT=1
disp1695
cat: /home/user/host-dvm-secret.txt: No such file or directory
```

Must-keep-working checks verified live in Arm 2 with the fix installed:
- Paranoid restore of a backup containing both a disposable template and an AppVM pointing `default_dispvm` at it succeeded (`exit 0`, zero property errors, `default_dispvm` preserved).
- Normal non-paranoid dom0 `qvm-backup-restore` of the same archive succeeded and kept `default_dispvm=e2e-u23v-priv-dvm`.
- `dom0` `qvm-prefs` clearing and setting `default_dispvm` worked as before.

Unit tests and linters on `main` (`e4f81ba1`): `pytest qubes/tests/ext_backup_restore.py` failed on stock (`1 failed, 2 passed`), passed with the fix (`3 passed`), and failed again on revert (`1 failed, 2 passed`). `black -l 80 --check` clean, `pylint` 10.00/10, `mypy` clean.

Scope notes: on the headless bare-metal test host (no `qvm-start-daemon` on `:0`), the live runs wrapped shipped `RestoreInDisposableVM` only to run inner `qvm-backup-restore` via `/bin/sh -c` instead of `xterm` and skip `qubes.WaitForSession`; `qubesd`, `85-admin-backup-restore.policy`, `disp-backup-restore`, and the shipped inner `qvm-backup-restore` ran unmodified. Live runs swapped `qubes/ext/backup_restore.py` on shipped `qubes-core-dom0-4.3.53-1.fc41` with SHA-256 verified before, during, and after revert rather than rebuilding a full RPM.

<details><summary>Arm 1 (before): bare-metal Qubes OS 4.3.2 stock paranoid restore</summary>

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

<details><summary>Arm 2 (after + 3 regressions) and Arm 3 (reverted stock): bare-metal Qubes OS 4.3.2</summary>

```text
=== backup-restore-default-dispvm ARMS 2 (PATCHED) + REGRESSIONS + ARM 3 (REVERTED) START 2026-12-14T06:43:13Z ===
HOST=dom0 BOOT_ID=2b9452b8-8c8e-474c-81a2-e988c10e27da KSM=0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen-hypervisor-4.19.6-7.fc41.x86_64
stock backup_restore.py: c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25  /usr/lib/python3.13/site-packages/qubes/ext/backup_restore.py
BKFILE=/home/user/u23v-bk/qubes-backup-2026-12-14T063444
=== SETUP REGRESSION BACKUP (in-backup disposable template) ===
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
   e2e-u23v-bkdvm |           VM |            0 |
     e2e-u23v-bk2 |           VM |            0 |
------------------+--------------+--------------+
      Total size: |                           0 |
------------------+--------------+--------------+
VMs not selected for backup:
 - debian-13-xfce
 - default-dvm
 - disp2915
 - disp5237
 - dom0
 - other-dvm
 - e2e-u23v-mgmt-dvm
 - e2e-u23v-mgmt-tpl
 - e2e-u23v-priv-dvm
 - e2e-u23v-src-bk
 - e2e-u23v-store
 - fedora-44-xfce



BKFILE_REG=/home/user/u23v-bk-reg/qubes-backup-2026-12-14T064323
=== ARM 2: INSTALLING PATCHED qubes/ext/backup_restore.py ===
patched backup_restore.py: 6af925ac9a77b478f0be0f7fc1902c6802a1ce676e36d8d7751fd880c5235afd  /usr/lib/python3.13/site-packages/qubes/ext/backup_restore.py
--- ARM 2a: Paranoid restore of malicious backup (default_dispvm=e2e-u23v-priv-dvm) ---
app: Starting restore process in a DisposableVM...
app: When operation completes, close its window manually.
qubesadmin.backup.dispvm: Restored domain e2e-u23v-src-bk was not tagged with restored-from-backup-* tag
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-u23v-src-bk...
qubesadmin.backup: Error setting e2e-u23v-src-bk.default_dispvm to e2e-u23v-priv-dvm: Failed to access 'default_dispvm' property
qubesadmin.backup: Extracting data: 68.4 MiB to restore
The following VMs are included in the backup:

-----------------+-------+----------------+-------+-------+
            name |  type |       template | netvm | label |
-----------------+-------+----------------+-------+-------+
 e2e-u23v-src-bk | AppVM | fedora-44-xfce |     - |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
ARM2_PARANOID_RC=0
default_dispvm        D  default-dvm
label                 -  red
netvm                 -  None
template              -  fedora-44-xfce
tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 
=== ARM 2 /home/user/boot-dispvm-probe.txt ===
EXIT=1
disp1695
cat: /home/user/host-dvm-secret.txt: No such file or directory
--- ARM 2b REGRESSION 1: Paranoid restore with in-backup disposable template (e2e-u23v-bkdvm + e2e-u23v-bk2) ---
app: Starting restore process in a DisposableVM...
app: When operation completes, close its window manually.
qubesadmin.backup.dispvm: Restored domain e2e-u23v-bk2 was not tagged with restored-from-backup-* tag
qubesadmin.backup.dispvm: Restored domain e2e-u23v-bkdvm was not tagged with restored-from-backup-* tag
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-u23v-bkdvm...
qubesadmin.backup: -> Restoring e2e-u23v-bk2...
qubesadmin.backup: Extracting data: 0 to restore
The following VMs are included in the backup:

----------------+-------+----------------+-------+--------+
           name |  type |       template | netvm |  label |
----------------+-------+----------------+-------+--------+
   e2e-u23v-bk2 | AppVM | fedora-44-xfce |     - | yellow |
 e2e-u23v-bkdvm | AppVM | fedora-44-xfce |     - | purple |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
exit code: 0
REG1_RC=0
e2e-u23v-bkdvm prefs:
default_dispvm        -  None
netvm                 -  None
template_for_dispvms  -  True
e2e-u23v-bk2 prefs:
default_dispvm        -  e2e-u23v-bkdvm
label                 -  yellow
netvm                 -  None
--- ARM 2c REGRESSION 2: Normal non-paranoid dom0 restore of BKFILE (must keep default_dispvm=e2e-u23v-priv-dvm) ---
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
REG2_NORMAL_RC=0
default_dispvm        -  e2e-u23v-priv-dvm
label                 -  red
netvm                 -  None
--- ARM 2d REGRESSION 3: dom0 qvm-prefs default_dispvm clear & set ---
after clear: 
after set: e2e-u23v-priv-dvm
=== ARM 3: REVERTING TO STOCK qubes/ext/backup_restore.py ===
reverted backup_restore.py: c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25  /usr/lib/python3.13/site-packages/qubes/ext/backup_restore.py
rpm -V qubes-core-dom0 after revert:
missing     /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.opt-1.pyc
..5....T.    /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.pyc
.M.......    /var/run/qubes
--- ARM 3: Paranoid restore on reverted stock (bug must return) ---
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
ARM3_PARANOID_RC=0
default_dispvm        -  e2e-u23v-priv-dvm
label                 -  red
netvm                 -  None
template              -  fedora-44-xfce
tags: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 
=== ARM 3 /home/user/boot-dispvm-probe.txt ===
EXIT=0
disp7716
U23V-HOST-DVM-SECRET-9f3a7c2e
=== backup-restore-default-dispvm ARMS 2+3 END 2026-12-14T06:46:38Z ===
FINAL rpm -V qubes-core-dom0: [missing     /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.opt-1.pyc
..5....T.    /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore.cpython-313.pyc
.M.......    /var/run/qubes]
```

</details>

<details><summary>Three-arm unit tests on main (e4f81ba1)</summary>

```text
========== backup-restore-default-dispvm 3-ARM UNIT TEST (python3 -B) ==========
TIMESTAMP=2026-12-14T06:42:20Z HOST=build-host BOOT_ID=f5499e3c-8777-430a-b19c-e05bdad32330
BASE=e4f81ba169bc5cd467c26ab9cf7f2970497a07af Merge remote-tracking branch 'origin/pr/1028'
PATCH=2aed63d5ae62647fccd93cf0c4832267ccd3e08b ext/backup_restore: restrict restored default_dispvm
--- ARM 1: BASELINE (origin/main backup_restore.py + new test) ---
c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25  qubes/ext/backup_restore.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 3 items

qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm FAILED [ 33%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_001_restore_dvm_can_use_restored_dvm PASSED [ 66%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_002_other_callers_unaffected PASSED [100%]

=================================== FAILURES ===================================
_______ TC_00_BackupRestore.test_000_restore_dvm_cannot_use_existing_dvm _______

    def test_000_restore_dvm_cannot_use_existing_dvm(self):
>       with self.assertRaises(qubes.exc.PermissionDenied):
E       AssertionError: PermissionDenied not raised

qubes/tests/ext_backup_restore.py:64: AssertionError
=============================== warnings summary ===============================
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm
==================== 1 failed, 2 passed, 1 warning in 0.46s ====================
ARM1_RC=1
--- ARM 2: PATCHED (fix/restore-default-dispvm) ---
6af925ac9a77b478f0be0f7fc1902c6802a1ce676e36d8d7751fd880c5235afd  qubes/ext/backup_restore.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 3 items

qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm PASSED [ 33%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_001_restore_dvm_can_use_restored_dvm PASSED [ 66%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_002_other_callers_unaffected PASSED [100%]

=============================== warnings summary ===============================
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
========================= 3 passed, 1 warning in 0.61s =========================
ARM2_RC=0
--- ARM 3: REVERTED (origin/main backup_restore.py + new test) ---
c02ffb933ac28f05dba90e5527e633efd039c34a42afc656368c8d0b1a346f25  qubes/ext/backup_restore.py
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin
configfile: setup.cfg
collecting ... collected 3 items

qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm FAILED [ 33%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_001_restore_dvm_can_use_restored_dvm PASSED [ 66%]
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_002_other_callers_unaffected PASSED [100%]

=================================== FAILURES ===================================
_______ TC_00_BackupRestore.test_000_restore_dvm_cannot_use_existing_dvm _______

    def test_000_restore_dvm_cannot_use_existing_dvm(self):
>       with self.assertRaises(qubes.exc.PermissionDenied):
E       AssertionError: PermissionDenied not raised

qubes/tests/ext_backup_restore.py:64: AssertionError
=============================== warnings summary ===============================
qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm
  /srv/qubes-lab/runs/verify-run/repos/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/ext_backup_restore.py::TC_00_BackupRestore::test_000_restore_dvm_cannot_use_existing_dvm
==================== 1 failed, 2 passed, 1 warning in 0.47s ====================
ARM3_RC=1
```

</details>

Written with AI assistance.
