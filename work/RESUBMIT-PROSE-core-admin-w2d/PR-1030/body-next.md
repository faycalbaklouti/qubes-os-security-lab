A backup that includes dom0 fails when a file in the dom0 home directory has the immutable flag. `qvm-backup` prints "Got empty response from qubesd", and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". Also, qubesd changes the owner of root-owned files in dom0 home to the dom0 user each time it prepares a backup with dom0, even for the wizard's summary.

Before qubesd reads dom0 home, it runs `sudo chown -R <user>` on it, and chown fails on an immutable file. The chown dates from 2012, when `qvm-backup` ran as the dom0 user and couldn't read some root-owned files (QubesOS/qubes-issues#492). Now qubesd reads dom0 home as root, and restore already gives the restored files to the dom0 user, so the chown can go. One thing changes beyond the fix: archives will record the real owner of root-owned files. One existing unit test of the backup summary asserted that the chown runs, so it now asserts that it doesn't.

I tested the fix on Qubes OS 4.3.2 in a virtual machine, with `qubes-core-dom0` 4.3.53 stock, rebuilt with the fix, and stock again. Dom0 home had an immutable file and root-owned files. I ran `qvm-backup` and `qvm-backup-restore` as the dom0 user, with a directory in dom0 as the backup destination. Stock showed both problems in both of its runs. With the fix, backup and restore worked, no owner in dom0 home changed, and the wizard showed the summary. The two new integration tests check that a root-owned file keeps its owner and that an immutable file can be backed up and restored. Both pass with the fix and fail on stock. The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md) has the logs of every run and the screenshots.

Qubes OS 4.3 is affected, and the commit cherry-picks cleanly onto `release4.3`.

<details><summary>Qubes Backup wizard on its summary page, full screen: stock 4.3.53, then rebuilt with this change</summary>

Screenshots: [screenshots/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/screenshots)

![Qubes Backup wizard with stock qubes-core-dom0 4.3.53](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/screenshots/A-stock-wizard-summary.png)

Stock 4.3.53: "Failed to get backup summary: insufficient permissions".

![Qubes Backup wizard with qubes-core-dom0 4.3.53 rebuilt with this change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/screenshots/B-rebuilt-wizard-summary.png)

Rebuilt with this change: the summary table, with dom0's home in its last row.

</details>

<details><summary>Before: stock qubes-core-dom0 4.3.53</summary>

Raw logs: the `A-` files in [live/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live)

```
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== backup summary (admin.backup.Info), arm A | 2026-12-14T21:23:48Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:23:48Z [as user] $ python3 /var/tmp/bk8867-info_as_manager.py
QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
the wizard then shows: "Failed to get backup summary: insufficient permissions"
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:root 600 regular file '/home/user/bk8867-root-owned.txt'
user:root 755 directory '/home/user/bk8867-root-dir'
user:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- qubesd journal since the call:
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'qubes-manager-backup-tmp' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== qvm-backup of dom0, arm A, case immutable | 2026-12-14T21:23:53Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:23:53Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.
Backup error: Got empty response from qubesd. See journalctl in dom0 for details.
Skipping error as summary is not required to execute backup
### exit=1
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:root 600 regular file '/home/user/bk8867-root-owned.txt'
user:root 755 directory '/home/user/bk8867-root-dir'
user:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 8
drwxr-xr-x 2 user root 4096 Dec 14 21:23 .
drwxrwxrwt 8 root root 4096 Dec 14 21:23 ..
--- qubesd journal since the call:
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'backup-run-5422' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Execute' dest=b'dom0' arg=b'backup-run-5422' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
fixture no-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
===== qvm-backup of dom0, arm A, case root-owned | 2026-12-14T21:23:54Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
### 2026-12-14T21:23:55Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Making a backup... 0.04%
Making a backup... 0.51%
Making a backup... 36.95%
Making a backup... 40.42%
Making a backup... 100.51%------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     10.8 MiB |
------------------+--------------+--------------+
      Total size: |                    10.8 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 (16 qubes listed; full log: live/A-3-backup-root-owned.log)
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:root 600 regular file '/home/user/bk8867-root-owned.txt'
user:root 755 directory '/home/user/bk8867-root-dir'
user:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
total 4640
drwxr-xr-x 2 user root    4096 Dec 14 21:23 .
drwxrwxrwt 8 root root    4096 Dec 14 21:23 ..
-rw-r--r-- 1 root root 4741120 Dec 14 21:24 qubes-2026-12-14T212355
--- qubesd journal since the call:
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Execute' dest=b'dom0' arg=b'backup-run-5422' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
tar: user/.cache/at-spi/bus: socket ignored
===== qvm-backup-restore of dom0 home, arm A, case root-owned | 2026-12-14T21:24:20Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
### 2026-12-14T21:24:20Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867/qubes-2026-12-14T212355
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
app: NOTE: The archived dom0 home directory will be restored to a new directory 'home-restore-<current-time>' created inside the dom0 home directory. Restored files should be copied or moved out of the new directory before using them.
qubesadmin.backup: -> Restoring dom0...
qubesadmin.backup: Extracting data: 10.8 MiB to restore
The following VMs are included in the backup:
------+---------+----------+-----------+-------+
 name |    type | template |     netvm | label |
------+---------+----------+-----------+-------+
 dom0 | AdminVM |      n/a | (default) | black |
qubesadmin.backup: Restoring home of user 'user' to 'home-restore-2026-12-14-212433' directory...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
new restore dir: /home/user/home-restore-2026-12-14-212433
--- restored copies (owner:group mode type name):
user:user 644 regular file '/home/user/home-restore-2026-12-14-212433/dom0-home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/home-restore-2026-12-14-212433/dom0-home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:user 600 regular file '/home/user/home-restore-2026-12-14-212433/dom0-home/user/bk8867-root-owned.txt'
user:user 755 directory '/home/user/home-restore-2026-12-14-212433/dom0-home/user/bk8867-root-dir'
user:user 644 regular file '/home/user/home-restore-2026-12-14-212433/dom0-home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/home-restore-2026-12-14-212433/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
--- content (original against restored):
same: bk8867-ordinary.txt
same: bk8867-root-owned.txt
same: bk8867-root-dir/inner.txt
--- files in the restored tree not owned by user:
(end)
===== integration tests, arm A | 2026-12-14T21:26:27Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
### 2026-12-14T21:26:27Z $ sha256sum /root/proof/tests/backup_rev.py
e3e838584323969a7a1af1b8f96e750e456611bc2bbbe44074009916c82ec5ad  /root/proof/tests/backup_rev.py
### exit=0
### 2026-12-14T21:26:27Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T21:26:28Z $ env HOME=/root timeout 3000 python3 /root/proof/run_integ_30.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
backup_rev/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
backup_rev/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
backup_rev/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup ... chown: changing ownership of '/home/user/test-inst-immutable': Operation not permitted
ERROR
======================================================================
ERROR: backup_rev/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backup_rev.py", line 638, in test_103_backup_dom0_immutable_file
    restored_home = self.backup_restore_dom0_home(user_info)
  File "/root/proof/tests/backup_rev.py", line 608, in backup_restore_dom0_home
    self.make_backup([self.app.domains[0]])
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/root/proof/tests/backup_rev.py", line 205, in make_backup
    backup = qubes.backup.Backup(
        self.app, vms, target_dir=target, **kwargs
    )
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 399, in __init__
    self._files_to_backup = self.get_files_to_backup()
                            ~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 469, in get_files_to_backup
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
======================================================================
FAIL: backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backup_rev.py", line 624, in test_102_backup_dom0_root_owned_file
    self.assertEqual(os.stat(path).st_uid, 0)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 1000 != 0
----------------------------------------------------------------------
Ran 4 tests in 39.013s
FAILED (failures=1, errors=1)
CalledProcessError(['sudo', 'chown', '-R', 'user', '/home/user']): stderr=None
### exit=1
### 2026-12-14T21:27:07Z $ systemctl start qubesd
### exit=0
### 2026-12-14T21:27:12Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
2026-12-14T21:27:59Z wizard, arm A, qubes-core-dom0-4.3.53-1.fc41.noarch qubes-manager-4.3.25-1.fc41.noarch
2026-12-14T21:28:02Z window 73400327: Qubes Backup
2026-12-14T21:28:12Z key alt+n (page 1 to 2)
2026-12-14T21:28:18Z key alt+n (page 2 to the summary)
2026-12-14T21:28:38Z ready for the screenshot
{'return': {}}
30-A-wizard-summary.png (1280, 800) 282 colours in a 64x40 sample
--- wizard output:
Terminated
```

</details>

<details><summary>After: qubes-core-dom0 4.3.53 rebuilt with this change</summary>

Raw logs: the `B-` files in [live/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live)

```
### 2026-12-14T21:28:49Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.pr1030.fc41  ########################################
qubes-core-dom0-4.3.53-1.fc41         ########################################
### exit=0
### 2026-12-14T21:29:03Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch
### exit=0
### 2026-12-14T21:29:03Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T21:29:10Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T21:29:10Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T21:29:10Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### 2026-12-14T21:29:10Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/backup.py
9341cea140183b5385b3d34ce35f7d72da264fde3371514d5a485f033da63d71  /usr/lib/python3.13/site-packages/qubes/backup.py
### exit=0
### 2026-12-14T21:29:10Z $ python3 -c import inspect, qubes.backup; print("Backup.get_files_to_backup runs chown:", "chown" in inspect.getsource(qubes.backup.Backup.get_files_to_backup))
Backup.get_files_to_backup runs chown: False
### exit=0
### 2026-12-14T21:29:10Z $ rpm -V qubes-core-dom0
.M.......    /var/run/qubes
### exit=1
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== backup summary (admin.backup.Info), arm B | 2026-12-14T21:29:11Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:29:11Z [as user] $ python3 /var/tmp/bk8867-info_as_manager.py
admin.backup.Info returned:
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     10.8 MiB |
------------------+--------------+--------------+
      Total size: |                    10.8 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 (16 qubes listed; full log: live/B-1-summary.log)
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- qubesd journal since the call:
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== qvm-backup of dom0, arm B, case immutable | 2026-12-14T21:29:11Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:29:11Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Making a backup... 0.04%
Making a backup... 0.51%
Making a backup... 100.51%------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     10.8 MiB |
------------------+--------------+--------------+
      Total size: |                    10.8 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 (16 qubes listed; full log: live/B-2-backup-immutable.log)
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 4640
drwxr-xr-x 2 user root    4096 Dec 14 21:29 .
drwxrwxrwt 8 root root    4096 Dec 14 21:29 ..
-rw-r--r-- 1 root root 4741120 Dec 14 21:29 qubes-2026-12-14T212912
--- qubesd journal since the call:
===== qvm-backup-restore of dom0 home, arm B, case immutable | 2026-12-14T21:29:25Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T21:29:25Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867/qubes-2026-12-14T212912
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
app: NOTE: The archived dom0 home directory will be restored to a new directory 'home-restore-<current-time>' created inside the dom0 home directory. Restored files should be copied or moved out of the new directory before using them.
qubesadmin.backup: -> Restoring dom0...
qubesadmin.backup: Extracting data: 10.8 MiB to restore
The following VMs are included in the backup:
------+---------+----------+-----------+-------+
 name |    type | template |     netvm | label |
------+---------+----------+-----------+-------+
 dom0 | AdminVM |      n/a | (default) | black |
qubesadmin.backup: Restoring home of user 'user' to 'home-restore-2026-12-14-212936' directory...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
new restore dir: /home/user/home-restore-2026-12-14-212936
--- restored copies (owner:group mode type name):
user:user 644 regular file '/home/user/home-restore-2026-12-14-212936/dom0-home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/home-restore-2026-12-14-212936/dom0-home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:user 600 regular file '/home/user/home-restore-2026-12-14-212936/dom0-home/user/bk8867-root-owned.txt'
user:user 755 directory '/home/user/home-restore-2026-12-14-212936/dom0-home/user/bk8867-root-dir'
user:user 644 regular file '/home/user/home-restore-2026-12-14-212936/dom0-home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/home-restore-2026-12-14-212936/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
--- content (original against restored):
same: bk8867-ordinary.txt
same: bk8867-root-owned.txt
same: bk8867-root-dir/inner.txt
--------------e------- /home/user/home-restore-2026-12-14-212936/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- files in the restored tree not owned by user:
(end)
fixture no-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
===== qvm-backup of dom0, arm B, case root-owned | 2026-12-14T21:29:36Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
### 2026-12-14T21:29:36Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Making a backup... 0.04%
Making a backup... 0.51%
Making a backup... 100.51%------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     10.8 MiB |
------------------+--------------+--------------+
      Total size: |                    10.8 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 (16 qubes listed; full log: live/B-3-backup-root-owned.log)
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
total 4640
drwxr-xr-x 2 user root    4096 Dec 14 21:29 .
drwxrwxrwt 8 root root    4096 Dec 14 21:29 ..
-rw-r--r-- 1 root root 4741120 Dec 14 21:29 qubes-2026-12-14T212937
--- qubesd journal since the call:
===== qvm-backup-restore of dom0 home, arm B, case root-owned | 2026-12-14T21:29:46Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T21:29:46Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867/qubes-2026-12-14T212937
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
app: NOTE: The archived dom0 home directory will be restored to a new directory 'home-restore-<current-time>' created inside the dom0 home directory. Restored files should be copied or moved out of the new directory before using them.
qubesadmin.backup: -> Restoring dom0...
qubesadmin.backup: Extracting data: 10.8 MiB to restore
The following VMs are included in the backup:
------+---------+----------+-----------+-------+
 name |    type | template |     netvm | label |
------+---------+----------+-----------+-------+
 dom0 | AdminVM |      n/a | (default) | black |
qubesadmin.backup: Restoring home of user 'user' to 'home-restore-2026-12-14-212955' directory...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
new restore dir: /home/user/home-restore-2026-12-14-212955
--- restored copies (owner:group mode type name):
user:user 644 regular file '/home/user/home-restore-2026-12-14-212955/dom0-home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/home-restore-2026-12-14-212955/dom0-home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:user 600 regular file '/home/user/home-restore-2026-12-14-212955/dom0-home/user/bk8867-root-owned.txt'
user:user 755 directory '/home/user/home-restore-2026-12-14-212955/dom0-home/user/bk8867-root-dir'
user:user 644 regular file '/home/user/home-restore-2026-12-14-212955/dom0-home/user/bk8867-root-dir/inner.txt'
stat: cannot statx '/home/user/home-restore-2026-12-14-212955/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
--- content (original against restored):
same: bk8867-ordinary.txt
same: bk8867-root-owned.txt
same: bk8867-root-dir/inner.txt
--- files in the restored tree not owned by user:
(end)
===== integration tests, arm B | 2026-12-14T21:31:31Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T21:31:31Z $ sha256sum /root/proof/tests/backup_rev.py
e3e838584323969a7a1af1b8f96e750e456611bc2bbbe44074009916c82ec5ad  /root/proof/tests/backup_rev.py
### exit=0
### 2026-12-14T21:31:31Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T21:31:31Z $ env HOME=/root timeout 3000 python3 /root/proof/run_integ_30.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
backup_rev/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
backup_rev/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored ... tar: user/.cache/at-spi/bus: socket ignored
ok
backup_rev/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup ... tar: user/.cache/at-spi/bus: socket ignored
ok
----------------------------------------------------------------------
Ran 4 tests in 60.396s
OK
### exit=0
### 2026-12-14T21:32:32Z $ systemctl start qubesd
### exit=0
### 2026-12-14T21:32:37Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
2026-12-14T21:33:44Z wizard, arm B, qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch qubes-manager-4.3.25-1.fc41.noarch
2026-12-14T21:33:47Z window 73400327: Qubes Backup
2026-12-14T21:33:57Z key alt+n (page 1 to 2)
2026-12-14T21:34:03Z key alt+n (page 2 to the summary)
2026-12-14T21:34:23Z ready for the screenshot
{'return': {}}
30-B-wizard-summary.png (1280, 800) 289 colours in a 64x40 sample
--- wizard output:
Terminated
```

</details>

<details><summary>Expected failure: test_102 with the restore client's own chown disabled, rebuilt package</summary>

Raw log: [live/B-7-restore-chown-disabled.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-7-restore-chown-disabled.log)

```
===== test_102 with restore's own chown disabled | 2026-12-14T21:32:37Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T21:32:37Z $ sha256sum /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
### exit=0
restore no longer changes the owner of home-restore-*
### 2026-12-14T21:32:37Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T21:32:37Z $ env HOME=/root timeout 1800 python3 /root/proof/run_integ_30.py test_102_backup_dom0_root_owned_file
backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
======================================================================
FAIL: backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backup_rev.py", line 626, in test_102_backup_dom0_root_owned_file
    self.assertEqual(os.stat(restored).st_uid, user_info.pw_uid)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 0 != 1000
----------------------------------------------------------------------
Ran 1 test in 22.311s
FAILED (failures=1)
### exit=1
### 2026-12-14T21:33:00Z $ sha256sum /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
### exit=0
### 2026-12-14T21:33:00Z $ systemctl start qubesd
### exit=0
### 2026-12-14T21:33:04Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
```

</details>

<details><summary>Stock package again</summary>

Raw logs: the `C-` files in [live/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live)

```
### 2026-12-14T21:34:33Z $ rpm -Uvh --oldpackage /root/proof/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
qubes-core-dom0-4.3.53-1.fc41         ########################################
qubes-core-dom0-4.3.53-1.pr1030.fc41  ########################################
### exit=0
### 2026-12-14T21:34:43Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
### exit=0
### 2026-12-14T21:34:43Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T21:34:50Z $ systemctl is-active qubesd qubes-qrexec-policy-daemon
active
active
### exit=0
### 2026-12-14T21:34:51Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/ext/admin.py /usr/lib/python3.13/site-packages/qubes/ext/gui.py /etc/qubes/policy.d/85-admin-backup-restore.policy
c5ddf2ec5cd47f2cc7fe29cea0959e55ade515279d6a22af35899ae069c6d2e6  /usr/lib/python3.13/site-packages/qubes/ext/admin.py
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
6b899b5fe4291ff990ed9077362bcb855db3af9e60e655eaca65f4d539c9d62e  /etc/qubes/policy.d/85-admin-backup-restore.policy
### exit=0
### 2026-12-14T21:34:51Z $ find /etc/qubes/policy.d -name *.rpm*
### exit=0
### 2026-12-14T21:34:51Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/backup.py
f2c38795b81b2d55574b30300e31e0e759fb1003aea824659271130c00fb63b2  /usr/lib/python3.13/site-packages/qubes/backup.py
### exit=0
### 2026-12-14T21:34:51Z $ python3 -c import inspect, qubes.backup; print("Backup.get_files_to_backup runs chown:", "chown" in inspect.getsource(qubes.backup.Backup.get_files_to_backup))
Backup.get_files_to_backup runs chown: True
### exit=0
### 2026-12-14T21:34:51Z $ rpm -V qubes-core-dom0
.M.......    /var/run/qubes
### exit=1
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== backup summary (admin.backup.Info), arm C | 2026-12-14T21:34:52Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:34:52Z [as user] $ python3 /var/tmp/bk8867-info_as_manager.py
QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
the wizard then shows: "Failed to get backup summary: insufficient permissions"
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:root 600 regular file '/home/user/bk8867-root-owned.txt'
user:root 755 directory '/home/user/bk8867-root-dir'
user:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- qubesd journal since the call:
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'qubes-manager-backup-tmp' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
fixture with-immutable created
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
===== qvm-backup of dom0, arm C, case immutable | 2026-12-14T21:34:53Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
root:root 755 directory '/home/user/bk8867-root-dir'
root:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T21:34:53Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.
Backup error: Got empty response from qubesd. See journalctl in dom0 for details.
Skipping error as summary is not required to execute backup
### exit=1
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/bk8867-ordinary.txt'
user:user 777 symbolic link '/home/user/bk8867-link' -> 'bk8867-ordinary.txt'
user:root 600 regular file '/home/user/bk8867-root-owned.txt'
user:root 755 directory '/home/user/bk8867-root-dir'
user:root 644 regular file '/home/user/bk8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 8
drwxr-xr-x 2 user root 4096 Dec 14 21:31 .
drwxrwxrwt 8 root root 4096 Dec 14 21:34 ..
--- qubesd journal since the call:
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'backup-run-14389' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Execute' dest=b'dom0' arg=b'backup-run-14389' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
               ^^^^^^^^^^^^^^^^^^^^^^^^
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
===== integration tests, arm C | 2026-12-14T21:35:31Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
### 2026-12-14T21:35:31Z $ sha256sum /root/proof/tests/backup_rev.py
e3e838584323969a7a1af1b8f96e750e456611bc2bbbe44074009916c82ec5ad  /root/proof/tests/backup_rev.py
### exit=0
### 2026-12-14T21:35:31Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T21:35:32Z $ env HOME=/root timeout 3000 python3 /root/proof/run_integ_30.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
backup_rev/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
backup_rev/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
backup_rev/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup ... chown: changing ownership of '/home/user/test-inst-immutable': Operation not permitted
ERROR
======================================================================
ERROR: backup_rev/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backup_rev.py", line 638, in test_103_backup_dom0_immutable_file
    restored_home = self.backup_restore_dom0_home(user_info)
  File "/root/proof/tests/backup_rev.py", line 608, in backup_restore_dom0_home
    self.make_backup([self.app.domains[0]])
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/root/proof/tests/backup_rev.py", line 205, in make_backup
    backup = qubes.backup.Backup(
        self.app, vms, target_dir=target, **kwargs
    )
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 399, in __init__
    self._files_to_backup = self.get_files_to_backup()
                            ~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 469, in get_files_to_backup
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
    ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
======================================================================
FAIL: backup_rev/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home keeps its owner and is restored
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/proof/tests/backup_rev.py", line 624, in test_102_backup_dom0_root_owned_file
    self.assertEqual(os.stat(path).st_uid, 0)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 1000 != 0
----------------------------------------------------------------------
Ran 4 tests in 47.043s
FAILED (failures=1, errors=1)
CalledProcessError(['sudo', 'chown', '-R', 'user', '/home/user']): stderr=None
### exit=1
### 2026-12-14T21:36:19Z $ systemctl start qubesd
### exit=0
### 2026-12-14T21:36:24Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
2026-12-14T21:37:09Z wizard, arm C, qubes-core-dom0-4.3.53-1.fc41.noarch qubes-manager-4.3.25-1.fc41.noarch
2026-12-14T21:37:11Z window 73400327: Qubes Backup
2026-12-14T21:37:21Z key alt+n (page 1 to 2)
2026-12-14T21:37:27Z key alt+n (page 2 to the summary)
2026-12-14T21:37:47Z ready for the screenshot
{'return': {}}
30-C-wizard-summary.png (1280, 800) 287 colours in a 64x40 sample
--- wizard output:
Terminated
```

</details>

<details><summary>Regression check: backup and restore of a qube without dom0, stock and rebuilt</summary>

Raw logs: [live/A-4-nodom0.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/A-4-nodom0.log) and [live/B-4-nodom0.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/live/B-4-nodom0.log)

```
===== backup and restore of a qube without dom0, arm A | 2026-12-14T21:24:33Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
### 2026-12-14T21:24:34Z $ qvm-create -l red bk8867-work
### exit=0
### 2026-12-14T21:24:35Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 bk8867-work
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
      bk8867-work |           VM |            0 |
------------------+--------------+--------------+
      Total size: |                           0 |
------------------+--------------+--------------+
VMs not selected for backup:
 (17 qubes listed; full log: live/A-4-nodom0.log)
### exit=0
total 48
drwxr-xr-x 2 user root  4096 Dec 14 21:24 .
drwxrwxrwt 8 root root  4096 Dec 14 21:25 ..
-rw-r--r-- 1 root root 40960 Dec 14 21:25 qubes-2026-12-14T212436
### 2026-12-14T21:25:55Z $ qvm-remove -f bk8867-work
### exit=0
### 2026-12-14T21:25:59Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867/qubes-2026-12-14T212436
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring bk8867-work...
qubesadmin.backup: Extracting data: 0 to restore
The following VMs are included in the backup:
-------------+-------+----------------+-----------+-------+
        name |  type |       template |     netvm | label |
-------------+-------+----------------+-----------+-------+
 bk8867-work | AppVM | fedora-44-xfce | (default) |   red |
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
### 2026-12-14T21:26:23Z $ qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL bk8867-work
bk8867-work|AppVM|fedora-44-xfce|red
### exit=0
### 2026-12-14T21:26:23Z $ qvm-remove -f bk8867-work
### exit=0
===== backup and restore of a qube without dom0, arm B | 2026-12-14T21:29:56Z | boot_id 7190011f-2e91-4f2f-8fe9-c3aed94307bb | qubes-core-dom0-4.3.53-1.pr1030.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T21:29:56Z $ qvm-create -l red bk8867-work
### exit=0
### 2026-12-14T21:29:58Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 bk8867-work
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
      bk8867-work |           VM |            0 |
------------------+--------------+--------------+
      Total size: |                           0 |
------------------+--------------+--------------+
VMs not selected for backup:
 (17 qubes listed; full log: live/B-4-nodom0.log)
### exit=0
total 48
drwxr-xr-x 2 user root  4096 Dec 14 21:29 .
drwxrwxrwt 8 root root  4096 Dec 14 21:30 ..
-rw-r--r-- 1 root root 40960 Dec 14 21:30 qubes-2026-12-14T212958
### 2026-12-14T21:30:55Z $ qvm-remove -f bk8867-work
### exit=0
### 2026-12-14T21:31:00Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867/qubes-2026-12-14T212958
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring bk8867-work...
qubesadmin.backup: Extracting data: 0 to restore
The following VMs are included in the backup:
-------------+-------+----------------+-----------+-------+
        name |  type |       template |     netvm | label |
-------------+-------+----------------+-----------+-------+
 bk8867-work | AppVM | fedora-44-xfce | (default) |   red |
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
### 2026-12-14T21:31:26Z $ qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL bk8867-work
bk8867-work|AppVM|fedora-44-xfce|red
### exit=0
### 2026-12-14T21:31:26Z $ qvm-remove -f bk8867-work
### exit=0
```

</details>

<details><summary>Unit test in a Fedora 41 container with the code of main, of the commit and with the chown put back, then black, pylint, mypy and four unit test modules</summary>

Raw logs: [unit/](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/unit)

```
### 2026-12-14T21:12:44Z commit 8e49acd89f48dd6d17facc08c8ec612e174b948a tree 131973b2732bdc59159f1c3815f2a73f4ae2d516, base a9419362d5b9acfb72f855c8037f8d7323180505
=== arm: main's code with the changed test ===
### files that differ from the commit: qubes/backup.py 
### ./run-tests qubes/tests/api_admin.py -k 'test_613_backup_info_dom0_to_dom0_home'
losetup: /tmp/tmp.UOYlildZLd: failed to set up loop device: No such file or directory
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_613_backup_info_dom0_to_dom0_home
1 failed, 303 deselected, 1 warning in 0.76s
### exit 1
=== arm: the commit ===
### files that differ from the commit: 
### ./run-tests qubes/tests/api_admin.py -k 'test_613_backup_info_dom0_to_dom0_home'
losetup: /tmp/tmp.KZbdp3IF0d: failed to set up loop device: No such file or directory
1 passed, 303 deselected, 1 warning in 0.53s
### exit 0
=== arm: the commit with the chown put back ===
### files that differ from the commit: qubes/backup.py 
### ./run-tests qubes/tests/api_admin.py -k 'test_613_backup_info_dom0_to_dom0_home'
losetup: /tmp/tmp.M6UhNpmSxi: failed to set up loop device: No such file or directory
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_613_backup_info_dom0_to_dom0_home
1 failed, 303 deselected, 1 warning in 0.71s
### exit 1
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
### 2026-12-14T21:11:21Z revision of #1030: commit 8e49acd89f48dd6d17facc08c8ec612e174b948a tree 131973b2732bdc59159f1c3815f2a73f4ae2d516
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
losetup: /tmp/tmp.DwKydbwdFj: failed to set up loop device: No such file or directory
328 passed, 5 skipped, 1 warning in 44.94s
### run-tests exit 0 2026-12-14T21:12:44Z
```

</details>

Fixes QubesOS/qubes-issues#8867

Models used: patch by Claude Opus 5.5 and Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5. Claude Opus 5.5 also verified the first version.

Written with AI assistance.
