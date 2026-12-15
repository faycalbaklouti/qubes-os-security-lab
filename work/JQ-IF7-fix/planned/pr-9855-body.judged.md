On a ZFS storage pool, every disposable leaves an empty `<container>/dispNNNN` dataset behind after it is removed, and so does every removed qube. The reporter of QubesOS/qubes-issues#9855 counted 9001 of them while `qvm-ls` listed no disposables. This still happens on Qubes OS 4.3.2.

Volumes live in a per-qube parent dataset that `zfs create -p`, `clone -p` and `rename -p` create on the fly. `ZFSVolume.remove()` destroyed only the volume, and `export_end()` likewise left behind the `.exported/<vid>` dataset that backups create. Both places had a FIXME about this.

This change resolves both FIXMEs. After removing a volume or an export, the driver destroys the parent with a non-recursive `zfs destroy`. A parent that still holds other volumes or snapshots stays, and the pool container itself is never touched. The reflink driver already does the same for its per-qube directory (`_remove_empty_dir()` in `ReflinkVolume.remove()`).

`clone_snapshot_to_volume_async()` now also records the parents that `zfs clone -p` creates in the cache, as create and rename already do. Without that, once `export_end()` has removed `.exported/<vid>`, `remove()` would skip an export that was never ended (an interrupted backup) and leave its clone behind.

`TC_10_ZFSPool` runs on a real ZFS pool in CI. With `main`'s `zfs.py`, four of its tests fail because the dataset stays. With this change, all 24 pass:

| `TC_10_ZFSPool` test | `main`'s `zfs.py` | this PR |
|---|---|---|
| `test_010_create_remove_saveonstop` | `testpool/vms/test-inst-appvm exists when it should not` | passed |
| `test_012_export_import` | `testpool/vms/.exported/testpool_vms_test-inst-appvm_root exists when it should not` | passed |
| `test_030_remove_cleans_parent_dataset` | `testpool/vms/test-inst-appvm exists when it should not` | passed |
| `test_031_remove_after_stop_cleans_dispvm_parent` | `testpool/vms/test-inst-disp exists when it should not` | passed |

The other 20 tests pass on both. One of them, the new `test_032`, covers the cache line: it fails when that line is removed.

Live on Qubes OS 4.3.2 with OpenZFS 2.4.5, comparing stock `qubes-core-dom0` 4.3.55 with a rebuild of it that includes this change:

| On the ZFS pool | Stock | With this change |
|---|---|---|
| 2 disposables run and closed | `disp3646` and `disp7347` left behind | none left |
| AppVM and disposable template removed | both parent datasets left behind | both removed |
| VM parent with a manual `@user-keep` snapshot, `qvm-remove` | not run | volume removed, parent and snapshot kept |

The live runs used a nested Qubes OS 4.3.2 lab, not bare metal or a `main` dom0. The package was built from `release4.3` with an earlier version of this commit: the same `zfs.py` changes, older tests. `release4.3`'s `zfs.py` differs from `main`'s only in the resize and import code, which this change doesn't touch. `TC_10_ZFSPool` ran on Ubuntu 24.04 with OpenZFS 2.2.2 userland and the 2.4.1 kernel module, not on CI's Fedora image. The interrupted-backup case was checked in `TC_10_ZFSPool` only. The commit cherry-picks cleanly onto `release4.3`, and `TC_10_ZFSPool` passes there too.

Proof and raw logs: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bf90caaf41583c8fd5ec0989c801ee437fe204c7/proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent/README.md)

<details><summary>TC_10_ZFSPool on a real ZFS pool: main's zfs.py, then this PR, then lint</summary>

```
=== Before: TC_10_ZFSPool with zfs.py from origin/main d6f47cb4 and the tests from the fix commit ===
$ hostname
<lab-host>
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
f5499e3c-8777-430a-b19c-e05bdad32330
[exit=0]
$ . /etc/os-release; echo $PRETTY_NAME
Ubuntu 24.04.5 LTS
$ uname -r
7.0.0-1021-aws
[exit=0]
$ zfs version
zfs-2.2.2-0ubuntu9.5
zfs-kmod-2.4.1-1ubuntu5.1
[exit=0]
$ python3 --version
Python 3.12.3
[exit=0]
$ python3 -m pytest --version
pytest 7.4.4
$ git log -1 --format='%H %s'
6297f84978534a9072d7a5d750088f3c4a774cbf storage/zfs: don't leave empty VM datasets behind
$ git status --short
M  qubes/storage/zfs.py
qubes-core-qrexec on PYTHONPATH (as in CI): main af10573
$ git checkout origin/main -- qubes/storage/zfs.py
$ PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py -k TC_10_ZFSPool
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /var/tmp/if7fix/qubes-core-admin
configfile: setup.cfg
collecting ... collected 33 items / 9 deselected / 24 selected

qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_000_harness PASSED       [  4%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_010_create_remove_saveonstop FAILED [  8%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_011_saveonstop_persists_data PASSED [ 12%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_012_export_import FAILED [ 16%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_013_resize_saveonstop PASSED [ 20%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_014_snaponstart_forgets_data PASSED [ 25%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_015_saveonstop_usage PASSED [ 29%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_016_resize_saveonstop PASSED [ 33%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_017_saveonstop_can_revert PASSED [ 37%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_018_saveonstop_clone_correct_data_when_clean PASSED [ 41%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_019_saveonstop_clone_correct_data_when_dirty PASSED [ 45%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_020_saveonstop_clone_from_snaponstart PASSED [ 50%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_021_saveonstop_clone_removed_lifo PASSED [ 54%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_022_saveonstop_clone_removed_fifo PASSED [ 58%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_023_forensics_feature PASSED [ 62%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_024_volume_names PASSED  [ 66%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_025_failed_import_volume_is_safe PASSED [ 70%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_026_snapshots_disabled PASSED [ 75%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_027_snapshots_disabled_removes_old_snapshots PASSED [ 79%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_028_prevent_export_when_volume_in_use PASSED [ 83%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_029_prevent_cloning_running_volume_with_snapshots_disabled PASSED [ 87%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_030_remove_cleans_parent_dataset FAILED [ 91%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_031_remove_after_stop_cleans_dispvm_parent FAILED [ 95%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_032_remove_cleans_unfinished_export PASSED [100%]

=================================== FAILURES ===================================
_______________ TC_10_ZFSPool.test_010_create_remove_saveonstop ________________

    def test_010_create_remove_saveonstop(self) -> None:
        """
        Test that a save_on_stop volume can be created and exists, then that
        it can be torn down and it vanished after teardown.
        """
        volume = self.get_vol(ONEMEG_SAVE_ON_STOP)
        self.rc(volume.create())
        self.assert_dataset_exists(volume.volume)
        self.assert_dataset_property_not_equals(
            volume.volume,
            "com.sun:auto-snapshot",
            "false",
        )
        self.rc(volume.remove())
        self.assert_dataset_does_not_exist(volume.volume)
>       self.assert_dataset_does_not_exist(volume.volume.rsplit("/", 1)[0])

qubes/tests/storage_zfs.py:402: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_dataset_does_not_exist(self, dataset: str) -> None:
        try:
            self.assert_dataset_exists(dataset)
        except AssertionError:
            return
>       assert 0, f"{dataset} exists when it should not"
E       AssertionError: testpool/vms/test-inst-appvm exists when it should not
E       assert 0

qubes/tests/storage_zfs.py:231: AssertionError
_____________________ TC_10_ZFSPool.test_012_export_import _____________________

    def test_012_export_import(self) -> None:
        """
        Test that writing to an exported volume does not make data go into the
        volume, but that *importing* data to the volume does make the data go
        into the volume.
        """
        volume = self.get_vol(ONEMEG_SAVE_ON_STOP)
        self.rc(volume.create())
    
        # Export volume to device.
        exported = self.rc(volume.export())
        prefixlen = len(zfs.ZVOL_DIR) + 1
        exported_vol = exported[prefixlen:]
        self.assert_dataset_property_equals(
            exported_vol,
            "com.sun:auto-snapshot",
            "false",
        )
        # Write to the exported device.  This should NOT make it into the
        # volume data, as the exported device is independent of the volume.
        self.write(exported, "test data")
        # Unexport the volume.
        self.rc(volume.export_end(exported))
    
        # Export volume to device again.
        exported = self.rc(volume.export())
        # Read from the exported device, verifying the data did not
        # make it into the volume.
        data = self.read(exported, 20)
        assert not data.startswith("test data")
        # Unexport the volume.
        self.rc(volume.export_end(exported))
    
        # Import the following (zero-length) data into the volume.
        import_path = self.rc(volume.import_data(volume.size))
    
        self.write(import_path, "test data")
        self.rc(volume.import_data_end(True))
        self.assertFalse(
            os.path.exists(import_path),
            f"{import_path} was not removed",
        )
    
        # Export the volume again to check that the data was imported.
        exported = self.rc(volume.export())
        data = self.read(exported, 20)
        assert data.startswith("test data")
        # Unexport the volume.
        self.rc(volume.export_end(exported))
>       self.assert_dataset_does_not_exist(volume.exported_volume_name())

qubes/tests/storage_zfs.py:475: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_dataset_does_not_exist(self, dataset: str) -> None:
        try:
            self.assert_dataset_exists(dataset)
        except AssertionError:
            return
>       assert 0, f"{dataset} exists when it should not"
E       AssertionError: testpool/vms/.exported/testpool_vms_test-inst-appvm_root exists when it should not
E       assert 0

qubes/tests/storage_zfs.py:231: AssertionError
_____________ TC_10_ZFSPool.test_030_remove_cleans_parent_dataset ______________

    def test_030_remove_cleans_parent_dataset(self) -> None:
        """Removing the last volume of a VM removes its empty parent dataset,
        but not while another volume of the VM still exists."""
        vm = ts.TestVM(self)
        vol_private = self.pool.init_volume(
            vm,
            ONEMEG_SAVE_ON_STOP(self.pool.name, name="private"),
        )
        vol_volatile = self.pool.init_volume(
            vm,
            _VOLCFG(
                self.pool.name,
                name="volatile",
                snap_on_start=False,
                save_on_stop=False,
            ),
        )
        assert isinstance(self.vols_created_during_test, list)
        self.vols_created_during_test.extend([vol_volatile, vol_private])
        parent = vol_private.volume.rsplit("/", 1)[0]
    
        self.rc(vol_private.create())
        self.rc(vol_volatile.start())
        self.assert_dataset_exists(parent)
        self.assert_dataset_exists(vol_private.volume)
        self.assert_dataset_exists(vol_volatile.volume)
    
        # Stopping and removing volatile keeps parent while private exists.
        self.rc(vol_volatile.stop())
        self.rc(vol_volatile.remove())
        self.assert_dataset_exists(parent)
        self.assert_dataset_exists(vol_private.volume)
    
        # Removing the last volume removes the parent dataset too.
        self.rc(vol_private.remove())
        self.assert_dataset_does_not_exist(vol_private.volume)
>       self.assert_dataset_does_not_exist(parent)

qubes/tests/storage_zfs.py:979: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_dataset_does_not_exist(self, dataset: str) -> None:
        try:
            self.assert_dataset_exists(dataset)
        except AssertionError:
            return
>       assert 0, f"{dataset} exists when it should not"
E       AssertionError: testpool/vms/test-inst-appvm exists when it should not
E       assert 0

qubes/tests/storage_zfs.py:231: AssertionError
________ TC_10_ZFSPool.test_031_remove_after_stop_cleans_dispvm_parent _________

    def test_031_remove_after_stop_cleans_dispvm_parent(self) -> None:
        """DispVM-like volumes deleted during stop() still clean up their
        parent dataset on remove()."""
        # The source belongs to another VM, like a template's root volume.
        source = self.get_vol(ONEMEG_SAVE_ON_STOP, name="031")
        self.rc(source.create())
        vm = ts.TestVM(self)
        vm.name = self.make_vm_name("disp")
        vol_root = self.pool.init_volume(
            vm,
            ONEMEG_SNAP_ON_START(self.pool.name, name="root", source=source),
        )
        vol_volatile = self.pool.init_volume(
            vm,
            _VOLCFG(
                self.pool.name,
                name="volatile",
                snap_on_start=False,
                save_on_stop=False,
            ),
        )
        assert isinstance(self.vols_created_during_test, list)
        self.vols_created_during_test.extend([vol_volatile, vol_root])
        parent = vol_root.volume.rsplit("/", 1)[0]
    
        self.rc(vol_root.start())
        self.rc(vol_volatile.start())
        self.assert_dataset_exists(parent)
    
        # stop() destroys both zvols, leaving an empty parent dataset.
        self.rc(vol_root.stop())
        self.rc(vol_volatile.stop())
        self.assert_dataset_does_not_exist(vol_root.volume)
        self.assert_dataset_does_not_exist(vol_volatile.volume)
        self.assert_dataset_exists(parent)
    
        # remove() cleans up the empty parent dataset.
        self.rc(vol_root.remove())
        self.rc(vol_volatile.remove())
>       self.assert_dataset_does_not_exist(parent)

qubes/tests/storage_zfs.py:1021: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 

    def assert_dataset_does_not_exist(self, dataset: str) -> None:
        try:
            self.assert_dataset_exists(dataset)
        except AssertionError:
            return
>       assert 0, f"{dataset} exists when it should not"
E       AssertionError: testpool/vms/test-inst-disp exists when it should not
E       assert 0

qubes/tests/storage_zfs.py:231: AssertionError
=============================== warnings summary ===============================
qubes/tests/storage_zfs.py:68
  /var/tmp/if7fix/qubes-core-admin/qubes/tests/storage_zfs.py:68: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/storage_zfs.py)
    class TestApp(qubes.Qubes):

qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_000_harness

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_010_create_remove_saveonstop
FAILED qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_012_export_import - As...
FAILED qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_030_remove_cleans_parent_dataset
FAILED qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_031_remove_after_stop_cleans_dispvm_parent
=========== 4 failed, 20 passed, 9 deselected, 2 warnings in 15.29s ============
[exit=1]
$ sudo zpool list; ls /var/tmp/testpool.img
no pools available
ls: cannot access '/var/tmp/testpool.img': No such file or directory

=== After: TC_10_ZFSPool with the fix commit ===
$ hostname
<lab-host>
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
f5499e3c-8777-430a-b19c-e05bdad32330
[exit=0]
$ . /etc/os-release; echo $PRETTY_NAME
Ubuntu 24.04.5 LTS
$ uname -r
7.0.0-1021-aws
[exit=0]
$ zfs version
zfs-2.2.2-0ubuntu9.5
zfs-kmod-2.4.1-1ubuntu5.1
[exit=0]
$ python3 --version
Python 3.12.3
[exit=0]
$ python3 -m pytest --version
pytest 7.4.4
$ git log -1 --format='%H %s'
6297f84978534a9072d7a5d750088f3c4a774cbf storage/zfs: don't leave empty VM datasets behind
$ git status --short
qubes-core-qrexec on PYTHONPATH (as in CI): main af10573
$ PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v -p no:cacheprovider qubes/tests/storage_zfs.py -k TC_10_ZFSPool
============================= test session starts ==============================
platform linux -- Python 3.12.3, pytest-7.4.4, pluggy-1.4.0 -- /usr/bin/python3
rootdir: /var/tmp/if7fix/qubes-core-admin
configfile: setup.cfg
collecting ... collected 33 items / 9 deselected / 24 selected

qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_000_harness PASSED       [  4%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_010_create_remove_saveonstop PASSED [  8%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_011_saveonstop_persists_data PASSED [ 12%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_012_export_import PASSED [ 16%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_013_resize_saveonstop PASSED [ 20%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_014_snaponstart_forgets_data PASSED [ 25%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_015_saveonstop_usage PASSED [ 29%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_016_resize_saveonstop PASSED [ 33%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_017_saveonstop_can_revert PASSED [ 37%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_018_saveonstop_clone_correct_data_when_clean PASSED [ 41%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_019_saveonstop_clone_correct_data_when_dirty PASSED [ 45%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_020_saveonstop_clone_from_snaponstart PASSED [ 50%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_021_saveonstop_clone_removed_lifo PASSED [ 54%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_022_saveonstop_clone_removed_fifo PASSED [ 58%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_023_forensics_feature PASSED [ 62%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_024_volume_names PASSED  [ 66%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_025_failed_import_volume_is_safe PASSED [ 70%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_026_snapshots_disabled PASSED [ 75%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_027_snapshots_disabled_removes_old_snapshots PASSED [ 79%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_028_prevent_export_when_volume_in_use PASSED [ 83%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_029_prevent_cloning_running_volume_with_snapshots_disabled PASSED [ 87%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_030_remove_cleans_parent_dataset PASSED [ 91%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_031_remove_after_stop_cleans_dispvm_parent PASSED [ 95%]
qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_032_remove_cleans_unfinished_export PASSED [100%]

=============================== warnings summary ===============================
qubes/tests/storage_zfs.py:68
  /var/tmp/if7fix/qubes-core-admin/qubes/tests/storage_zfs.py:68: PytestCollectionWarning: cannot collect test class 'TestApp' because it has a __init__ constructor (from: qubes/tests/storage_zfs.py)
    class TestApp(qubes.Qubes):

qubes/tests/storage_zfs.py::TC_10_ZFSPool::test_000_harness

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
================ 24 passed, 9 deselected, 2 warnings in 19.24s =================
[exit=0]
$ sudo zpool list; ls /var/tmp/testpool.img
no pools available
ls: cannot access '/var/tmp/testpool.img': No such file or directory

=== Lint on the fix commit ===
$ hostname
<lab-host>
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
f5499e3c-8777-430a-b19c-e05bdad32330
[exit=0]
$ . /etc/os-release; echo $PRETTY_NAME
Ubuntu 24.04.5 LTS
$ uname -r
7.0.0-1021-aws
[exit=0]
$ zfs version
zfs-2.2.2-0ubuntu9.5
zfs-kmod-2.4.1-1ubuntu5.1
[exit=0]
$ python3 --version
Python 3.12.3
[exit=0]
$ python3 -m pytest --version
pytest 7.4.4
$ git log -1 --format='%H %s'
6297f84978534a9072d7a5d750088f3c4a774cbf storage/zfs: don't leave empty VM datasets behind
$ git status --short
qubes-core-qrexec on PYTHONPATH (as in CI): main af10573
$ black --version
black, 26.12.0 (compiled: yes)
Python (CPython) 3.12.3
$ black -l80 --check --diff qubes/storage/zfs.py qubes/tests/storage_zfs.py
All done! ✨ 🍰 ✨
2 files would be left unchanged.
[exit=0]
$ pylint --version
pylint 4.2.0
astroid 4.4.1
Python 3.12.3 (main, Nov 25 2026, 18:13:16) [GCC 13.3.0]
$ pylint --rcfile=.pylintrc qubes/storage/zfs.py qubes/tests/storage_zfs.py



------------------------------------
Your code has been rated at 10.00/10

[exit=0]
$ mypy --version
mypy 2.4.1 (compiled: yes)
$ mypy --ignore-missing-imports qubes/storage/zfs.py
qubes/vm/dispvm.py:773: error: "Iterator[Future[Any]]" has no attribute "__aiter__" (not async iterable)  [attr-defined]
Found 1 error in 1 file (checked 1 source file)
[exit=1]
--- same mypy command on unmodified origin/main d6f47cb4 (git worktree)
d6f47cb426bfe65aff8cc444d37cde7e147d5c3d Merge remote-tracking branch 'origin/pr/925'
$ mypy --ignore-missing-imports qubes/storage/zfs.py
qubes/vm/dispvm.py:773: error: "Iterator[Future[Any]]" has no attribute "__aiter__" (not async iterable)  [attr-defined]
Found 1 error in 1 file (checked 1 source file)
[exit=1]
```

</details>

<details><summary>Live before: stock qubes-core-dom0 4.3.55-1.fc41 on OpenZFS 2.4.5</summary>

```
=== Environment (nested Qubes OS 4.3.2 lab) ===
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

<details><summary>Live after: qubes-core-dom0 4.3.55-2.if7.fc41 with this change (disposables, persistence, snapshot safety)</summary>

```
=== Environment (nested Qubes OS 4.3.2 lab) ===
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

<details><summary>Live regression: default LVM thin pool (vm-pool)</summary>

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

Fixes QubesOS/qubes-issues#9855

Written with AI assistance.
