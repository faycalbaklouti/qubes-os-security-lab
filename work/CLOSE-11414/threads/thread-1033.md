Fetched anonymously from the GitHub REST API at 2026-12-14T15:19:26Z.

# QubesOS/qubes-core-admin#1033

- url: https://github.com/QubesOS/qubes-core-admin/pull/1033
- title: ext/backup_restore: restrict restored default_dispvm [sec:low]
- state: open
- author: faycalbaklouti (CONTRIBUTOR)
- created: 2026-12-14T07:35:47Z, updated: 2026-12-14T15:12:54Z, closed: None
- labels: 
- assignees: 
- comments: 3
- head: faycalbaklouti:fix/restore-default-dispvm 90386348bde9aaaff53fabd5f11452039dc172c1
- base: QubesOS:main e4f81ba169bc5cd467c26ab9cf7f2970497a07af
- mergeable_state: unstable, merged: False, commits: 1, changed_files: 4, +107 -1

## Body

In paranoid mode, the restore DisposableVM can set a restored qube's `default_dispvm` to any existing disposable template. With this change it can only set it to a disposable template restored in the same run, or clear it.

Security grounds: paranoid mode is for backups you don't trust. Whoever crafted the backup (or code that compromises the restore DisposableVM while it parses the backup) can point a restored qube at an existing disposable template that is not in the backup. Once the user starts the restored qube, `qubes.VMShell * @anyvm @dispvm allow` in `90-default.policy` lets it start a disposable of that template without a prompt and read the template's private volume. On bare-metal Qubes OS 4.3.2, an offline restored qube read a file from another disposable template this way; with the change, the restore could not set the property and the qube stayed on the default disposable template. Any qube can already use the global default disposable template, and paranoid restore is rarely used, hence `sec:low`.

`85-admin-backup-restore.policy` lets callers tagged `backup-restore-mgmt` call `admin.vm.property.Set` on qubes tagged `backup-restore-in-progress`. `BackupRestoreExtension` now also handles `admin-permission:admin.vm.property.Set`: for such a caller, `default_dispvm` must be empty or name a qube tagged `backup-restore-in-progress`. Unknown names still fail as before (`QubesPropertyValueError`), and dom0 and other callers are not affected. The new test module is registered in `qubes/tests/__init__.py` and in the RPM file list.

A side effect: a backup restored in paranoid mode no longer keeps a `default_dispvm` that names a disposable template already on the system. The restore logs `Error setting <qube>.default_dispvm ...` and the qube uses the default until it is set again with `qvm-prefs`. Restores without `--paranoid-mode` keep it.

My open #1026 adds `admin.vm.Create.DispVM` for the restore DisposableVM. As written, that would let it create a named disposable of any existing disposable template, putting that template's data into a qube whose settings come from the backup. I'll limit it in #1026 the same way before it can be merged.

Fixes QubesOS/qubes-issues#11414

### Tested

Live on bare-metal Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, Xen 4.19.6, KSM off), stock, patched and reverted. The patched `qubes/ext/backup_restore.py` (sha256 `6af925ac`) is the file from this commit, swapped into the installed package. An RPM built from this branch (`rpmbuild` of `rpm_spec/core-dom0.spec.in` on Fedora 41) contains the same file and the new test module; without the spec line, the build stops with `Installed (but unpackaged) file(s) found: /usr/lib/python3.13/site-packages/qubes/tests/ext_backup_restore.py`. Proof folder with all logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a909faa89b21127c2e16b6ed7f483a15e2a9ebfe/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md

| Arm | `qubes/ext/backup_restore.py` | Restored `default_dispvm` | Restored qube at boot |
|---|---|---|---|
| 1. stock 4.3.53 | stock | `e2e-u23v-priv-dvm` | `disp8670` read `U23V-HOST-DVM-SECRET-9f3a7c2e` |
| 2. patched | this commit | `default-dvm` (the default) | `disp1695`: `No such file or directory` |
| 3. reverted | stock | `e2e-u23v-priv-dvm` | `disp7716` read `U23V-HOST-DVM-SECRET-9f3a7c2e` |

```text
# stock
default_dispvm        -  e2e-u23v-priv-dvm
EXIT=0
disp8670
U23V-HOST-DVM-SECRET-9f3a7c2e

# patched
qubesadmin.backup: Error setting e2e-u23v-src-bk.default_dispvm to e2e-u23v-priv-dvm: Failed to access 'default_dispvm' property
default_dispvm        D  default-dvm
EXIT=1
disp1695
cat: /home/user/host-dvm-secret.txt: No such file or directory
```

With the patch installed, these kept working: a paranoid restore of a backup holding both a disposable template and a qube that uses it (no errors, `default_dispvm` kept), a restore of the first backup from dom0 without `--paranoid-mode` (`default_dispvm` kept), and clearing and setting `default_dispvm` with `qvm-prefs` in dom0.

Unit tests on `main`: `test_000_restore_dvm_cannot_use_existing_dvm` fails without the change and passes with it (`pytest qubes/tests/ext_backup_restore.py`: 1 failed and 2 passed, then 3 passed, then 1 failed and 2 passed after the revert). `black -l 80`, `pylint` and `mypy` report nothing. The commit cherry-picks cleanly onto `release4.3`.

The test machine has no GUI session, so the test wrapper started the inner `qvm-backup-restore` with `/bin/sh -c` instead of `xterm` and skipped `qubes.WaitForSession`. qubesd, the policy, the restore DisposableVM and the inner `qvm-backup-restore` were unmodified.

<details><summary>Arm 1, stock 4.3.53: paranoid restore and start of the restored qube (verbatim; lab host names removed)</summary>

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

<details><summary>Arm 2, patched, with 3 regression checks, then Arm 3, reverted (verbatim; lab host names removed)</summary>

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

<details><summary>Unit tests on main (e4f81ba1): without the change, with it, reverted</summary>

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


## Comments (3)

### codecov[bot] (NONE), 2026-12-14T07:49:55Z (edited 2026-12-14T07:49:55Z)

https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7691464354

## [Codecov](https://app.codecov.io/gh/QubesOS/qubes-core-admin/pull/1033?dropdown=coverage&src=pr&el=h1&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS) Report
:white_check_mark: All modified and coverable lines are covered by tests.
:white_check_mark: Project coverage is 74.03%. Comparing base ([`e4f81ba`](https://app.codecov.io/gh/QubesOS/qubes-core-admin/commit/e4f81ba169bc5cd467c26ab9cf7f2970497a07af?dropdown=coverage&el=desc&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS)) to head ([`9038634`](https://app.codecov.io/gh/QubesOS/qubes-core-admin/commit/90386348bde9aaaff53fabd5f11452039dc172c1?dropdown=coverage&el=desc&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS)).

<details><summary>Additional details and impacted files</summary>



```diff
@@            Coverage Diff             @@
##             main    #1033      +/-   ##
==========================================
+ Coverage   74.00%   74.03%   +0.02%     
==========================================
  Files          61       61              
  Lines       14613    14625      +12     
==========================================
+ Hits        10815    10828      +13     
+ Misses       3798     3797       -1     
```

| [Flag](https://app.codecov.io/gh/QubesOS/qubes-core-admin/pull/1033/flags?src=pr&el=flags&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS) | Coverage Δ | |
|---|---|---|
| [unittests](https://app.codecov.io/gh/QubesOS/qubes-core-admin/pull/1033/flags?src=pr&el=flag&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS) | `74.03% <100.00%> (+0.02%)` | :arrow_up: |

Flags with carried forward coverage won't be shown. [Click here](https://docs.codecov.io/docs/carryforward-flags?utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS#carryforward-flags-in-the-pull-request-comment) to find out more.
</details>

[:umbrella: View full report in Codecov by Harness](https://app.codecov.io/gh/QubesOS/qubes-core-admin/pull/1033?dropdown=coverage&src=pr&el=continue&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS).   
:loudspeaker: Have feedback on the report? [Share it here](https://about.codecov.io/codecov-pr-comment-feedback/?utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS).
<details><summary> :rocket: New features to boost your workflow: </summary>

- :snowflake: [Test Analytics](https://docs.codecov.com/docs/test-analytics): Detect flaky tests, report on failures, and find test suite problems.
</details>

### ben-grande (CONTRIBUTOR), 2026-12-14T13:46:47Z (edited 2026-12-14T13:46:47Z)

https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009

I don't think this analysis is correct. A disposable template private volume shouldn't hold any secrets as it can be the base of multiple disposables, and in case it holds secrets (which it shouldn't), it can also happen even without restoring from paranoid mode.

If we don't want the restored qube to be able to do anything, we can add a `prohibit-start` feature (which the user must manually remove later). We'd have to see if people are using `paranoid-mode` for metadata parsing in a disposable, or for domain contents, but I guess it is all the same, as it first requires decrypting the backup to be able to read either. The benefit of `prohibit-start` feature is to avoid the qube from `autostart`ing on the host boot.

Other issues with paranoid-mode is that it hasn't been kept up to date. Manual page says it doesn't keep PCI assignements, and what about other device assignments introduced in the last two years?

These are just some ideas, wait for Marek's input.

### marmarek (MEMBER), 2026-12-14T15:12:54Z (edited 2026-12-14T15:12:54Z)

https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7703714228

See my comment in the related issue.

## Reviews (0)

## Inline review comments (0)

## Timeline (5 events)

- 2026-12-14T07:30:28Z | committed | faycalbaklouti | 90386348bde9 ext/backup_restore: restrict restored default_dispvm
- 2026-12-14T07:35:50Z | cross-referenced | faycalbaklouti | from https://github.com/QubesOS/qubes-issues/issues/11414 (open, faycalbaklouti) Paranoid restore: crafted backup can point default_dispvm at an existing disposable template [sec:low]
- 2026-12-14T07:49:55Z | commented | codecov[bot] | https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7691464354 
- 2026-12-14T13:46:47Z | commented | ben-grande | https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7701030009 
- 2026-12-14T15:12:54Z | commented | marmarek | https://github.com/QubesOS/qubes-core-admin/pull/1033#issuecomment-7703714228 
