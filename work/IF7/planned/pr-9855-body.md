When a VM or disposable on a ZFS storage pool is removed, Qubes deletes its child zvols (`root`, `private`, `volatile`) but leaves the empty `<container>/<vm_name>` parent dataset behind forever. Systems that run disposables on ZFS accumulate thousands of orphaned `<container>/dispXXXX` datasets.

Because `zfs create -p`, `zfs clone -p`, and `zfs rename -p` create the intermediate parent dataset automatically, `ZFSAccessor.remove_empty_dataset_async()` now destroys an empty dataset strictly inside `self.root` using non-recursive `zfs destroy`. `ZFSVolume.remove()` calls it after removing the volume (including when `stop()` already deleted the zvols, as happens for disposables), and `ZFSVolume.export_end()` uses the same helper to clean up empty per-volume `.exported/<vid>` datasets. `clone_snapshot_to_volume_async()` also calls `_ack_exists_nl(dest)` so recreating a previously removed VM name updates the cache. Non-recursive destroy leaves datasets with remaining volumes, child datasets, or user snapshots untouched.

Observed on a real OpenZFS 2.4.5 pool (`testpool/vms`) in a nested Qubes OS 4.3.2 lab (`KSM on at L0`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-dom0` `4.3.55-1.fc41` stock `release4.3` vs `4.3.55-2.if7.fc41` with this commit cherry-picked):

| Check on `testpool/vms` | Stock `4.3.55-1.fc41` | Patched `4.3.55-2.if7.fc41` |
|---|---|---|
| 2 disposables run and closed (`qvm-ls` shows 0 `disp*`) | 2 leaked datasets (`disp3646`, `disp7347`) | 0 leaked `disp*` datasets |
| AppVM persistence + `qvm-remove` | `e2e-if7-app` dataset left behind | data persisted across restart; `e2e-if7-app` dataset removed |
| Disposable template `qvm-remove` | `e2e-if7-dvm` dataset left behind | `e2e-if7-dvm` dataset removed |
| Parent dataset with manual `@user-keep` snapshot on `qvm-remove` | n/a | zvol removed; parent and `@user-keep` preserved |

```
# Stock 4.3.55-1.fc41 after 2 disposables + AppVM/dvm removal
testpool/vms/disp3646       24K  18.9G    24K  none
testpool/vms/disp7347       24K  18.9G    24K  none
testpool/vms/e2e-if7-app    24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm    24K  18.9G    24K  none

# Patched 4.3.55-2.if7.fc41 after same workflow
testpool                    320K  18.9G    24K  /testpool
testpool/vms                 48K  18.9G    24K  none
testpool/vms/.tmp            24K  18.9G    24K  none
```

Tested live on Qubes OS 4.3.2 (`qvm-run --dispvm`, AppVM persistence and removal, manual snapshot preservation, `qvm-backup` `export()`/`export_end()` cleanup, and default LVM thin pool AppVM regression) and in Fedora 41 (Python 3.13.9: `TC_01_ZFSPool_solidstate` 10/10 passed, `pylint 3.3.7` 10.00/10, `mypy 1.16.0` clean, `black --line-length 80 --check` clean). The commit cherry-picks cleanly onto `release4.3`.

Not tested: `TC_10_ZFSPool` requires 32 GiB free in `/var/tmp` and was not run directly inside the 20 GiB nested dom0 disk; its remove-after-stop and multi-volume behaviors were tested live through `qubesd` instead. `test_remove_empty_dataset_async` exercises the new helper directly rather than failing on unmodified `main` (the behavioral before/after proof is the live dom0 run). Live runs used a nested 4.3.2 lab (`release4.3` RPM) rather than bare metal or an R4.4 `main` dom0.

Proof and raw logs: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/248e3967a686d7e67e92f105fa9bb1c265259f02/proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/README.md)

<details><summary>Before: stock 4.3.55-1.fc41 on OpenZFS 2.4.5 in nested Qubes 4.3.2 dom0</summary>

```
=== Environment (nested Qubes OS 4.3.2 lab, KSM on at L0) ===
$ hostname
dom0
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
aee693a0-2753-4b96-8692-e8e67314f7e2
[exit=0]
$ uname -r
6.18.64-1.qubes.fc41.x86_64
[exit=0]
$ xl info | grep xen_version
xen_version            : 4.19.6
$ rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]
$ zfs --version
zfs-2.4.5-1
zfs-kmod-2.4.5-1
[exit=0]

=== Before: stock qubes-core-dom0-4.3.55-1.fc41 on ZFS pool testpool/vms ===
$ zfs list -t all -r testpool
NAME           USED  AVAIL  REFER  MOUNTPOINT
testpool       230K  18.9G    24K  /testpool
testpool/vms    24K  18.9G    24K  none
[exit=0]
$ qubes-prefs default_pool test-zfs
[exit=0]
$ qvm-create --class AppVM --template fedora-44-xfce --label red -P test-zfs e2e-if7-dvm
[exit=0]
$ qvm-prefs e2e-if7-dvm template_for_dispvms true
[exit=0]
$ qvm-prefs e2e-if7-dvm netvm 
[exit=0]
$ qvm-prefs e2e-if7-dvm memory 400
[exit=0]
$ qvm-prefs e2e-if7-dvm maxmem 800
[exit=0]
$ qvm-prefs e2e-if7-dvm vcpus 1
[exit=0]
$ qvm-prefs e2e-if7-dvm qrexec_timeout 180
[exit=0]
$ qvm-run --pass-io --dispvm=e2e-if7-dvm -- echo DISPVM_BEFORE_1
DISPVM_BEFORE_1
[exit=0]
$ qvm-run --pass-io --dispvm=e2e-if7-dvm -- echo DISPVM_BEFORE_2
DISPVM_BEFORE_2
[exit=0]
$ qvm-ls --raw-list | grep '^disp[0-9]' | wc -l
0
$ zfs list -t all -r testpool
NAME                                                                    USED  AVAIL  REFER  MOUNTPOINT
testpool                                                                374K  18.9G    24K  /testpool
testpool/vms                                                            132K  18.9G    24K  none
testpool/vms/.tmp                                                        24K  18.9G    24K  none
testpool/vms/disp3646                                                    24K  18.9G    24K  none
testpool/vms/disp7347                                                    24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm                                                 36K  18.9G    24K  none
testpool/vms/e2e-if7-dvm/private                                         12K  18.9G    12K  -
testpool/vms/e2e-if7-dvm/private@qubes:after-create:1797120900.259570     0B      -    12K  -
testpool/vms/e2e-if7-dvm/private@qubes-clean-rprlctyp                     0B      -    12K  -
[exit=0]
$ qvm-create --class AppVM --template fedora-44-xfce --label red -P test-zfs e2e-if7-app
[exit=0]
$ qvm-remove -f e2e-if7-app
[exit=0]
$ qvm-remove -f e2e-if7-dvm
[exit=0]
$ qubes-prefs default_pool vm-pool
[exit=0]
$ zfs list -t all -r testpool
NAME                       USED  AVAIL  REFER  MOUNTPOINT
testpool                   378K  18.9G    24K  /testpool
testpool/vms               144K  18.9G    24K  none
testpool/vms/.tmp           24K  18.9G    24K  none
testpool/vms/disp3646       24K  18.9G    24K  none
testpool/vms/disp7347       24K  18.9G    24K  none
testpool/vms/e2e-if7-app    24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm    24K  18.9G    24K  none
[exit=0]
```

</details>

<details><summary>After: patched 4.3.55-2.if7.fc41 on OpenZFS 2.4.5 (disposables, persistence, snapshot safety)</summary>

```
=== Environment (nested Qubes OS 4.3.2 lab, KSM on at L0) ===
$ hostname
dom0
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
aee693a0-2753-4b96-8692-e8e67314f7e2
[exit=0]
$ uname -r
6.18.64-1.qubes.fc41.x86_64
[exit=0]
$ rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin
qubes-core-dom0-4.3.55-2.if7.fc41.noarch
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]

=== After: patched qubes-core-dom0-4.3.55-2.if7.fc41 on ZFS pool testpool/vms ===
$ zfs list -t all -r testpool
NAME           USED  AVAIL  REFER  MOUNTPOINT
testpool       243K  18.9G    24K  /testpool
testpool/vms    24K  18.9G    24K  none
[exit=0]
$ qubes-prefs default_pool test-zfs
[exit=0]
$ qvm-create --class AppVM --template fedora-44-xfce --label red -P test-zfs e2e-if7-dvm
[exit=0]
$ qvm-prefs e2e-if7-dvm template_for_dispvms true
[exit=0]
$ qvm-prefs e2e-if7-dvm netvm 
[exit=0]
$ qvm-prefs e2e-if7-dvm memory 400
[exit=0]
$ qvm-prefs e2e-if7-dvm maxmem 800
[exit=0]
$ qvm-prefs e2e-if7-dvm vcpus 1
[exit=0]
$ qvm-prefs e2e-if7-dvm qrexec_timeout 180
[exit=0]
$ qvm-run --pass-io --dispvm=e2e-if7-dvm -- echo DISPVM_AFTER_1
DISPVM_AFTER_1
[exit=0]
$ qvm-run --pass-io --dispvm=e2e-if7-dvm -- echo DISPVM_AFTER_2
DISPVM_AFTER_2
[exit=0]
$ qvm-ls --raw-list | grep '^disp[0-9]' | wc -l
0
$ zfs list -t all -r testpool
NAME                                                                    USED  AVAIL  REFER  MOUNTPOINT
testpool                                                                346K  18.9G    24K  /testpool
testpool/vms                                                             84K  18.9G    24K  none
testpool/vms/.tmp                                                        24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm                                                 36K  18.9G    24K  none
testpool/vms/e2e-if7-dvm/private                                         12K  18.9G    12K  -
testpool/vms/e2e-if7-dvm/private@qubes:after-create:1797121009.295365     0B      -    12K  -
testpool/vms/e2e-if7-dvm/private@qubes-clean-pcuwdohc                     0B      -    12K  -
[exit=0]

=== AppVM persistence and removal on ZFS ===
$ qvm-create --class AppVM --template fedora-44-xfce --label red -P test-zfs e2e-if7-app
[exit=0]
$ qvm-prefs e2e-if7-app netvm 
[exit=0]
$ qvm-prefs e2e-if7-app memory 400
[exit=0]
$ qvm-prefs e2e-if7-app maxmem 800
[exit=0]
$ qvm-prefs e2e-if7-app vcpus 1
[exit=0]
$ qvm-prefs e2e-if7-app qrexec_timeout 180
[exit=0]
$ qvm-run --pass-io e2e-if7-app -- sh -c 'echo ZFS_PERSIST_OK > /home/user/persist.txt && sync'
[exit=0]
$ qvm-shutdown --wait e2e-if7-app
[exit=0]
$ qvm-run --pass-io e2e-if7-app -- cat /home/user/persist.txt
ZFS_PERSIST_OK
[exit=0]
$ qvm-shutdown --wait e2e-if7-app
[exit=0]
$ qvm-remove -f e2e-if7-app
[exit=0]
$ zfs list -t all -r testpool
NAME                                                                    USED  AVAIL  REFER  MOUNTPOINT
testpool                                                                369K  18.9G    24K  /testpool
testpool/vms                                                             84K  18.9G    24K  none
testpool/vms/.tmp                                                        24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm                                                 36K  18.9G    24K  none
testpool/vms/e2e-if7-dvm/private                                         12K  18.9G    12K  -
testpool/vms/e2e-if7-dvm/private@qubes:after-create:1797121009.295365     0B      -    12K  -
testpool/vms/e2e-if7-dvm/private@qubes-clean-pcuwdohc                     0B      -    12K  -
[exit=0]

=== Safety check: parent dataset with a user snapshot is preserved on qvm-remove ===
$ qvm-create --class AppVM --template fedora-44-xfce --label red -P test-zfs e2e-if7-snap
[exit=0]
$ zfs snapshot testpool/vms/e2e-if7-snap@user-keep
[exit=0]
$ qvm-remove -f e2e-if7-snap
[exit=0]
$ zfs list -t all -r testpool
NAME                                                                    USED  AVAIL  REFER  MOUNTPOINT
testpool                                                                417K  18.9G    24K  /testpool
testpool/vms                                                            108K  18.9G    24K  none
testpool/vms/.tmp                                                        24K  18.9G    24K  none
testpool/vms/e2e-if7-dvm                                                 36K  18.9G    24K  none
testpool/vms/e2e-if7-dvm/private                                         12K  18.9G    12K  -
testpool/vms/e2e-if7-dvm/private@qubes:after-create:1797121009.295365     0B      -    12K  -
testpool/vms/e2e-if7-dvm/private@qubes-clean-pcuwdohc                     0B      -    12K  -
testpool/vms/e2e-if7-snap                                                24K  18.9G    24K  none
testpool/vms/e2e-if7-snap@user-keep                                       0B      -    24K  -
[exit=0]
$ zfs destroy -r testpool/vms/e2e-if7-snap
[exit=0]

=== Remove disposable template and verify clean ZFS pool ===
$ qvm-remove -f e2e-if7-dvm
[exit=0]
$ qubes-prefs default_pool vm-pool
[exit=0]
$ zfs list -t all -r testpool
NAME                USED  AVAIL  REFER  MOUNTPOINT
testpool            320K  18.9G    24K  /testpool
testpool/vms         48K  18.9G    24K  none
testpool/vms/.tmp    24K  18.9G    24K  none
[exit=0]
```

</details>

<details><summary>Regression: default LVM thin pool (vm-pool)</summary>

```
=== Normal-use regression on default LVM thin pool (vm-pool) ===
$ rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin
qubes-core-dom0-4.3.55-2.if7.fc41.noarch
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]
$ qubes-prefs default_pool
vm-pool
[exit=0]
$ qvm-pool ls
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      zfs
[exit=0]
$ qvm-create --class AppVM --template fedora-44-xfce --label red e2e-if7-lvm
[exit=0]
$ qvm-prefs e2e-if7-lvm netvm 
[exit=0]
$ qvm-prefs e2e-if7-lvm memory 400
[exit=0]
$ qvm-prefs e2e-if7-lvm maxmem 800
[exit=0]
$ qvm-prefs e2e-if7-lvm vcpus 1
[exit=0]
$ qvm-prefs e2e-if7-lvm qrexec_timeout 180
[exit=0]
$ qvm-run --pass-io e2e-if7-lvm -- echo LVM_APPVM_OK
LVM_APPVM_OK
[exit=0]
$ qvm-shutdown --wait e2e-if7-lvm
[exit=0]
$ qvm-remove -f e2e-if7-lvm
[exit=0]
$ qvm-ls --raw-list | grep '^e2e-if7' | wc -l
0
```

</details>

<details><summary>Unit tests (TC_01_ZFSPool_solidstate 10/10), pylint, mypy, and black</summary>

```
=== Unit tests, pylint, mypy & black for QubesOS/qubes-core-admin (#9855) ===
$ git log -1 --oneline fix/zfs-remove-empty-parent
c6023498 storage/zfs: remove empty VM parent dataset when removing volumes
$ git log -1 --oneline origin/main
d6f47cb4 Merge remote-tracking branch 'origin/pr/925'

--- Post-fix: TC_01_ZFSPool_solidstate pytest ---
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0 -- /usr/bin/python3
cachedir: .pytest_cache
rootdir: /work/qubes-core-admin
configfile: setup.cfg
collecting ... collected 33 items / 23 deselected / 10 selected

qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_dataset_in_root PASSED [ 10%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_dd PASSED     [ 20%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_fail_unless_exists_async PASSED [ 30%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_is_clean_snapshot PASSED [ 40%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_random_string PASSED [ 50%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_remove_empty_dataset_async PASSED [ 60%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_timestamp_to_revision PASSED [ 70%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_volume_exists_after_pool_import PASSED [ 80%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_volume_exists_caches_missing_volume PASSED [ 90%]
qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_wait_for_device_async PASSED [100%]

=============================== warnings summary ===============================
qubes/tests/storage_zfs.py:68
  /work/qubes-core-admin/qubes/tests/storage_zfs.py:68: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/storage_zfs.py)
    class TestApp(qubes.Qubes):

qubes/tests/storage_zfs.py::TC_01_ZFSPool_solidstate::test_dataset_in_root
  /work/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
================ 10 passed, 23 deselected, 2 warnings in 1.04s =================
[exit=0]

--- Pylint on qubes/storage/zfs.py and qubes/tests/storage_zfs.py ---


Report
======
1000 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |1      |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |13     |NC         |NC         |61.54       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |104    |NC         |NC         |71.15       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |18     |NC         |NC         |55.56       |0.00     |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    qubes (qubes.storage.zfs)
      \-exc (qubes.storage.zfs)
      \-utils (qubes.storage.zfs)



2936 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |1861   |63.39 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |687    |23.40 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |183    |6.23  |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |205    |6.98  |NC       |NC         |
+----------+-------+------+---------+-----------+



Duplication
-----------

+-------------------------+------+---------+-----------+
|                         |now   |previous |difference |
+=========================+======+=========+===========+
|nb duplicated lines      |0     |NC       |NC         |
+-------------------------+------+---------+-----------+
|percent duplicated lines |0.000 |NC       |NC         |
+-------------------------+------+---------+-----------+



Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10

[exit=0]

--- Mypy on qubes/storage/zfs.py ---
Success: no issues found in 1 source file
[exit=0]

--- Black (--line-length 80 --check) ---
All done! ✨ 🍰 ✨
2 files would be left unchanged.
[exit=0]
```

</details>

Fixes QubesOS/qubes-issues#9855

Written with AI assistance.
