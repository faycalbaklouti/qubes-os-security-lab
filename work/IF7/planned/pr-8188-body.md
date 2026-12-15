`qvm-pool ls` (and legacy `qvm-pool -l`) fails without listing any pools if `admin.pool.Info` fails for a single configured pool, such as a ZFS pool on a disconnected disk or a pool denied by policy.

Catch `QubesException` per pool when reading `pool.driver` in `qvm_pool.list_pools` and `qvm_pool_legacy.list_pools`. Working pools are still listed, the failing pool is shown with `(error)` in the `DRIVER` column, and the failure reason is printed as a warning on stderr. Explicit `qvm-pool info <broken-pool>` continues to fail with exit code 1.

Observed with an exported OpenZFS 2.4.5 pool (`testpool`, registered as `test-zfs`) in a nested Qubes OS 4.3.2 lab (`KSM on at L0`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, Xen `4.19.6`, `qubes-core-admin-client` `4.3.36-1.fc41` stock vs `4.3.36-2.if7.fc41` built from `release4.3` + cherry-pick):

```
# Stock 4.3.36-1.fc41
$ qvm-pool ls
qvm-pool: error: cannot open 'testpool': no such pool
[exit=1]

# With fix (4.3.36-2.if7.fc41)
$ qvm-pool ls
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      (error)
Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool
[exit=0]
```

Tested live on Qubes OS 4.3.2 (`qvm-pool ls`, `qvm-pool`, `qvm-pool -l`, `qvm-pool info`, and normal-use regression after `zpool import` plus `add`/`set`/`remove` on a `file` pool) and with unit tests in Fedora 41 (Python 3.13.9: 3 new tests fail on `main`, 19/19 pass with the fix; `pylint 3.3.7` rates 10.00/10). The touched files are identical between `main` and `release4.3`, and the commit cherry-picks cleanly to `release4.3`.

Not tested: policy-denied `admin.pool.Info` from a non-dom0 management qube was verified by unit test (`test_002_list_inaccessible_pool`), not live from a management qube; live runs used a nested 4.3.2 lab (`release4.3` RPM) rather than bare metal or an R4.4 `main` dom0.

Proof and raw logs: [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/53b2c82c1f2e1a5d794d982df1306438c1477d4a/proofs/QubesOS__qubes-core-admin-client__qvm-pool-list-broken-pool/README.md)

<details><summary>Before: stock 4.3.36-1.fc41 in nested Qubes 4.3.2 dom0</summary>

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
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
[exit=0]
$ zfs --version
zfs-2.4.5-1
zfs-kmod-2.4.5-1
[exit=0]

=== Before: stock qubes-core-admin-client-4.3.36-1.fc41 with exported ZFS pool testpool ===
$ zpool list
no pools available
[exit=0]
$ qvm-pool ls
qvm-pool: error: cannot open 'testpool': no such pool

[exit=1]
$ qvm-pool
qvm-pool: error: cannot open 'testpool': no such pool

[exit=1]
$ qvm-pool -l
Traceback (most recent call last):
  File "/usr/bin/qvm-pool", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_pool.py", line 215, in main
    if uses_legacy_options(args, app):
       ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_pool.py", line 208, in uses_legacy_options
    qubesadmin.tools.qvm_pool_legacy.main(args, app)
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_pool_legacy.py", line 167, in main
    list_pools(args.app)
    ~~~~~~~~~~^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_pool_legacy.py", line 55, in list_pools
    result += [(pool.name, pool.driver)]
                           ^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/storage.py", line 392, in driver
    return self.config['driver']
           ^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/storage.py", line 360, in config
    pool_info_data = self.app.qubesd_call(
        'dom0', 'admin.pool.Info', self.name, None)
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.StoragePoolException: cannot open 'testpool': no such pool

[exit=1]
$ qvm-pool info vm-pool
name                vm-pool
driver              lvm_thin
ephemeral_volatile  False
revisions_to_keep   2
size                91591016448
thin_pool           vm-pool
usage               24207505647
volume_group        qubes_dom0
[exit=0]
$ qvm-pool info test-zfs
qvm-pool: error: cannot open 'testpool': no such pool

[exit=1]
```

</details>

<details><summary>After: patched 4.3.36-2.if7.fc41 in nested Qubes 4.3.2 dom0</summary>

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
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]

=== After: patched qubes-core-admin-client-4.3.36-2.if7.fc41 with exported ZFS pool testpool ===
$ zpool list
no pools available
[exit=0]
$ qvm-pool ls
--- stdout ---
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      (error)
--- stderr ---
Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool
[exit=0]
$ qvm-pool
--- stdout ---
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      (error)
--- stderr ---
Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool
[exit=0]
$ qvm-pool -l
--- stdout ---
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      (error)
--- stderr ---
Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool
[exit=0]
$ qvm-pool info vm-pool
name                vm-pool
driver              lvm_thin
ephemeral_volatile  False
revisions_to_keep   2
size                91591016448
thin_pool           vm-pool
usage               24207505647
volume_group        qubes_dom0
[exit=0]
$ qvm-pool info test-zfs
qvm-pool: error: cannot open 'testpool': no such pool

[exit=1]
```

</details>

<details><summary>Regression: re-imported ZFS pool and normal qvm-pool operations</summary>

```
=== Normal-use regression: re-import testpool and exercise qvm-pool commands ===
$ rpm -q qubes-core-admin-client python3-qubesadmin
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]
$ qvm-pool ls
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      zfs
[exit=0]
$ qvm-pool -l
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      zfs
[exit=0]
$ qvm-pool drivers
DRIVER        OPTIONS
callback      conf_id
file          revisions_to_keep, dir_path, ephemeral_volatile
file-reflink  revisions_to_keep, dir_path, setup_check, ephemeral_volatile
linux-kernel  dir_path
lvm_thin      revisions_to_keep, volume_group, thin_pool, ephemeral_volatile
zfs           revisions_to_keep, container, ephemeral_volatile, snap_on_start_forensics
[exit=0]
$ qvm-pool info test-zfs
name                     test-zfs
container                testpool/vms
driver                   zfs
ephemeral_volatile       False
revisions_to_keep        1
size                     20937965568
snap_on_start_forensics  False
usage                    350208
[exit=0]
$ qvm-pool add e2e-if7-file file -o dir_path=/var/tmp/e2e-if7-filepool
[exit=0]
$ qvm-pool ls
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      zfs
e2e-if7-file  file
[exit=0]
$ qvm-pool info e2e-if7-file
name                e2e-if7-file
dir_path            /var/tmp/e2e-if7-filepool
driver              file
ephemeral_volatile  False
revisions_to_keep   1
size                20957446144
usage               7931834368
[exit=0]
$ qvm-pool set e2e-if7-file -o revisions_to_keep=0
[exit=0]
$ qvm-pool info e2e-if7-file
name                e2e-if7-file
dir_path            /var/tmp/e2e-if7-filepool
driver              file
ephemeral_volatile  False
revisions_to_keep   0
size                20957446144
usage               7931834368
[exit=0]
$ qvm-pool remove e2e-if7-file
[exit=0]
$ qvm-pool ls
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      zfs
[exit=0]
```

</details>

<details><summary>Unit tests (pre-fix fail, post-fix 19/19 pass) and pylint</summary>

```
=== Unit tests & pylint for QubesOS/qubes-core-admin-client (#8188) ===
$ git log -1 --oneline fix/qvm-pool-list-broken-pool
9b69c4a qvm-pool: list working pools when one pool fails to report info
$ git log -1 --oneline origin/main
9bd168a Merge remote-tracking branch 'origin/pr/535'

--- Pre-fix: new tests against origin/main ---
WARNING: Running pip as the 'root' user can result in broken permissions and conflicting behaviour with the system package manager, possibly rendering your system unusable.It is recommended to use a virtual environment instead: https://pip.pypa.io/warnings/venv. Use the --root-user-action option if you know what you are doing and want to suppress this warning.
test_000_list (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_000_list) ... ok
test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_001_list_broken_pool) ... ERROR
test_002_list_inaccessible_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_002_list_inaccessible_pool) ... ERROR
test_010_drivers (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_010_drivers) ... ok
test_020_add (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_020_add) ... ok
test_021_add_multiple (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_021_add_multiple) ... ok
test_030_remove (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_030_remove) ... ok
test_031_remove_multiple (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_031_remove_multiple) ... ok
test_040_info (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_040_info) ... ok
test_050_set (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_050_set) ... ok
test_051_set_invalid (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_051_set_invalid) ... python3 -m unittest: error: Setting option prop is not supported for pool pool-lvm

ok
test_000_list (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_000_list) ... ok
test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_001_list_broken_pool) ... ERROR
test_010_list_drivers (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_010_list_drivers) ... ok
test_020_add (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_020_add) ... ok
test_030_remove (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_030_remove) ... ok
test_040_info (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_040_info) ... ok
test_050_set (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_050_set) ... ok
test_051_set_invalid (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_051_set_invalid) ... usage: python3 -m unittest [--verbose] [--quiet] [--help] [--version]
                           [-o options] [-l | -i POOLNAME | -a NAME DRIVER |
                           -r NAME | -s POOLNAME | --help-drivers]
python3 -m unittest: error: setting pool option pool-lvm is not supported
ok

======================================================================
ERROR: test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_001_list_broken_pool)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 222, in main
    args.func(args)
    ~~~~~~~~~^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 46, in list_pools
    result += [(pool.name, pool.driver)]
                           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 430, in driver
    return self.config['driver']
           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 398, in config
    pool_info_data = self.app.qubesd_call(
        'dom0', 'admin.pool.Info', self.name, None)
  File "/work/qubes-core-admin-client/qubesadmin/tests/__init__.py", line 209, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/base.py", line 141, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.StoragePoolException: cannot open 'testpool': no such pool


During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/tests/tools/qvm_pool.py", line 63, in test_001_list_broken_pool
    qubesadmin.tools.qvm_pool.main(['list'], app=self.app))
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 224, in main
    parser.error_runtime(str(e))
    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/__init__.py", line 433, in error_runtime
    self.exit(exit_code, '{}: error: {}\n'.format(self.prog, message))
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/argparse.py", line 2645, in exit
    _sys.exit(status)
    ~~~~~~~~~^^^^^^^^
SystemExit: 1

======================================================================
ERROR: test_002_list_inaccessible_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_002_list_inaccessible_pool)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 398, in config
    pool_info_data = self.app.qubesd_call(
        'dom0', 'admin.pool.Info', self.name, None)
  File "/work/qubes-core-admin-client/qubesadmin/tests/__init__.py", line 209, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/base.py", line 119, in _parse_qubesd_response
    raise qubesadmin.exc.QubesDaemonAccessError(
        'Got empty response from qubesd. See journalctl in dom0 for '
        'details.')
qubesadmin.exc.QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 222, in main
    args.func(args)
    ~~~~~~~~~^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 46, in list_pools
    result += [(pool.name, pool.driver)]
                           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 430, in driver
    return self.config['driver']
           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 401, in config
    raise qubesadmin.exc.QubesPropertyAccessError('config')
qubesadmin.exc.QubesPropertyAccessError: Failed to access 'config' property

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/tests/tools/qvm_pool.py", line 85, in test_002_list_inaccessible_pool
    qubesadmin.tools.qvm_pool.main(['list'], app=self.app))
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 224, in main
    parser.error_runtime(str(e))
    ~~~~~~~~~~~~~~~~~~~~^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/__init__.py", line 433, in error_runtime
    self.exit(exit_code, '{}: error: {}\n'.format(self.prog, message))
    ~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/argparse.py", line 2645, in exit
    _sys.exit(status)
    ~~~~~~~~~^^^^^^^^
SystemExit: 1

======================================================================
ERROR: test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_001_list_broken_pool)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/work/qubes-core-admin-client/qubesadmin/tests/tools/qvm_pool_legacy.py", line 63, in test_001_list_broken_pool
    qubesadmin.tools.qvm_pool.main(['-l'], app=self.app))
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 215, in main
    if uses_legacy_options(args, app):
       ~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool.py", line 208, in uses_legacy_options
    qubesadmin.tools.qvm_pool_legacy.main(args, app)
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool_legacy.py", line 167, in main
    list_pools(args.app)
    ~~~~~~~~~~^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/tools/qvm_pool_legacy.py", line 55, in list_pools
    result += [(pool.name, pool.driver)]
                           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 430, in driver
    return self.config['driver']
           ^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/storage.py", line 398, in config
    pool_info_data = self.app.qubesd_call(
        'dom0', 'admin.pool.Info', self.name, None)
  File "/work/qubes-core-admin-client/qubesadmin/tests/__init__.py", line 209, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/work/qubes-core-admin-client/qubesadmin/base.py", line 141, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.StoragePoolException: cannot open 'testpool': no such pool


----------------------------------------------------------------------
Ran 19 tests in 0.063s

FAILED (errors=3)
[exit=1]

--- Post-fix: full qvm_pool + qvm_pool_legacy unit tests ---
test_000_list (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_000_list) ... ok
test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_001_list_broken_pool) ... ok
test_002_list_inaccessible_pool (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_002_list_inaccessible_pool) ... ok
test_010_drivers (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_010_drivers) ... ok
test_020_add (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_020_add) ... ok
test_021_add_multiple (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_021_add_multiple) ... ok
test_030_remove (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_030_remove) ... ok
test_031_remove_multiple (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_031_remove_multiple) ... ok
test_040_info (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_040_info) ... ok
test_050_set (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_050_set) ... ok
test_051_set_invalid (qubesadmin.tests.tools.qvm_pool.TC_00_qvm_pool.test_051_set_invalid) ... python3 -m unittest: error: Setting option prop is not supported for pool pool-lvm

ok
test_000_list (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_000_list) ... ok
test_001_list_broken_pool (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_001_list_broken_pool) ... ok
test_010_list_drivers (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_010_list_drivers) ... ok
test_020_add (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_020_add) ... ok
test_030_remove (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_030_remove) ... ok
test_040_info (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_040_info) ... ok
test_050_set (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_050_set) ... ok
test_051_set_invalid (qubesadmin.tests.tools.qvm_pool_legacy.TC_00_qvm_pool_legacy.test_051_set_invalid) ... usage: python3 -m unittest [--verbose] [--quiet] [--help] [--version]
                           [-o options] [-l | -i POOLNAME | -a NAME DRIVER |
                           -r NAME | -s POOLNAME | --help-drivers]
python3 -m unittest: error: setting pool option pool-lvm is not supported
ok

----------------------------------------------------------------------
Ran 19 tests in 0.061s

OK
[exit=0]

--- Pylint on touched files ---


Report
======
359 statements analysed.

Statistics by type
------------------

+---------+-------+-----------+-----------+------------+---------+
|type     |number |old number |difference |%documented |%badname |
+=========+=======+===========+===========+============+=========+
|module   |4      |NC         |NC         |50.00       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|class    |7      |NC         |NC         |71.43       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|method   |29     |NC         |NC         |34.48       |0.00     |
+---------+-------+-----------+-----------+------------+---------+
|function |18     |NC         |NC         |100.00      |0.00     |
+---------+-------+-----------+-----------+------------+---------+



External dependencies
---------------------
::

    qubesadmin (qubesadmin.tools.qvm_pool,qubesadmin.tools.qvm_pool_legacy)
      \-exc (qubesadmin.tools.qvm_pool,qubesadmin.tools.qvm_pool_legacy)
      \-tests (qubesadmin.tests.tools.qvm_pool,qubesadmin.tests.tools.qvm_pool_legacy)
      \-tools 
        \-qvm_pool (qubesadmin.tests.tools.qvm_pool,qubesadmin.tests.tools.qvm_pool_legacy)



808 lines have been analyzed

Raw metrics
-----------

+----------+-------+------+---------+-----------+
|type      |number |%     |previous |difference |
+==========+=======+======+=========+===========+
|code      |503    |62.25 |NC       |NC         |
+----------+-------+------+---------+-----------+
|docstring |126    |15.59 |NC       |NC         |
+----------+-------+------+---------+-----------+
|comment   |76     |9.41  |NC       |NC         |
+----------+-------+------+---------+-----------+
|empty     |103    |12.75 |NC       |NC         |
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
```

</details>

Fixes QubesOS/qubes-issues#8188

Written with AI assistance.
