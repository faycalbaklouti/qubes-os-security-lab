Backing up dom0 fails when any file in dom0's home is immutable (`chattr +i`), and every backup that includes dom0 changes the owner of root-owned files in that home. Both come from the `sudo chown -R <user> <home>` that `Backup` runs first, even when the backup tool only asks for the summary (`admin.backup.Info`). `chown` fails on an immutable file even when its owner is already right. qubesd doesn't catch that `CalledProcessError`, so the client gets an empty reply and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". `chown -R` also keeps going after the error, so even a failed backup has already changed the owner of every other root-owned file.

The chown came in for QubesOS/qubes-issues#492 in 2012, when `qvm-backup` ran as the dom0 user and its tar couldn't read root-owned files such as a `.bash_history` left by `sudo bash`. Now qubesd runs that tar as root, and restore already gives the restored files to the user: a restore run as the user can't create root-owned files, and qubesadmin runs `chown -R` on `home-restore-*` afterwards. This PR removes the chown, so a backup no longer changes anything in dom0's home. Root-owned files keep their owner there and in the archive, and their restored copies still belong to the user. If you'd rather keep user-owned entries in the archive, `tar --owner` on the dom0-home tar would do it without touching the files; I left it out because restore already sets the owner.

The new integration tests `test_102_backup_dom0_root_owned_file` and `test_103_backup_dom0_immutable_file`, asked for in the issue, back up dom0 and restore its home, then check that the original file is unchanged and the restored copy belongs to the user. `test_102` also fails if restore stops giving the restored files to the user (checked by disabling restore's own chown). In `test_613`, `admin.backup.Info` is now expected not to call `check_call`. The commit cherry-picks cleanly onto `release4.3`.

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) as the dom0 user, with `qubes-core-dom0` 4.3.53 from the repository, then 4.3.53 rebuilt with this commit, then the stock 4.3.53 again (the removed lines are the same in 4.3.53, `release4.3` and `main`). With an immutable file in dom0 home, 4.3.53 fails as reported and changes root-owned files to `user`. With the fix, the summary, `qvm-backup` and `qvm-backup-restore` work and nothing in the home changes. Reinstalling 4.3.53 brings the failure back. Full logs and screenshots: [proof and raw logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a20963d204f8b77f4859dc74369a9a8a5b65ec62/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md).

| With dom0 selected | 4.3.53 | With this PR |
|---|---|---|
| Immutable file in home: backup summary in the wizard | "Failed to get backup summary: insufficient permissions" | summary shown |
| Immutable file in home: `qvm-backup ... dom0` | exit 1, "Got empty response from qubesd" | exit 0, and `qvm-backup-restore` exit 0 |
| Root-owned files in home after the backup | changed to `user:root`, also when the backup failed | unchanged |
| Restored copies in `home-restore-*` | owned by `user` | owned by `user` |
| `test_102` / `test_103` | fail / error | pass |

| 4.3.53 | With this PR |
|---|---|
| ![Qubes Backup wizard on 4.3.53: Failed to get backup summary: insufficient permissions](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/a20963d204f8b77f4859dc74369a9a8a5b65ec62/proofs/QubesOS__qubes-core-admin__dom0-home-chown/screenshots/before-4.3.53-wizard-summary.png) | ![Qubes Backup wizard with this PR: the backup summary table](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/a20963d204f8b77f4859dc74369a9a8a5b65ec62/proofs/QubesOS__qubes-core-admin__dom0-home-chown/screenshots/after-fix-wizard-summary.png) |

<details><summary>Before: stock qubes-core-dom0 4.3.53, immutable file in dom0 home</summary>

```
===== info A | 2026-12-14T04:36:52.985Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T04:36:56.964Z [as user] $ python3 /var/tmp/r8867-info_as_manager.py
QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
-> the backup wizard shows: "Failed to get backup summary: insufficient permissions"
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
user:root 600 regular file '/home/user/r8867-root-owned.txt'
user:root 755 directory '/home/user/r8867-root-dir'
user:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- qubesd journal since the call:
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'qubes-manager-backup-tmp' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
===== backup A immutable | 2026-12-14T04:32:25.113Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T04:32:31.101Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk dom0

Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.

Backup error: Got empty response from qubesd. See journalctl in dom0 for details.
Skipping error as summary is not required to execute backup

### exit=1
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
user:root 600 regular file '/home/user/r8867-root-owned.txt'
user:root 755 directory '/home/user/r8867-root-dir'
user:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 8
drwxr-xr-x 2 user root 4096 Dec 14 04:31 .
drwxrwxrwt 8 root root 4096 Dec 14 04:31 ..
--- qubesd journal since the call:
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'backup-run-5245' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Execute' dest=b'dom0' arg=b'backup-run-5245' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
```

</details>

<details><summary>After: 4.3.53 rebuilt with this commit (immutable file, then root-owned files only, then a backup without dom0)</summary>

```
===== info B | 2026-12-14T04:53:04.662Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T04:53:07.252Z [as user] $ python3 /var/tmp/r8867-info_as_manager.py
admin.backup.Info returned:
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     11.4 MiB |
------------------+--------------+--------------+
      Total size: |                    11.4 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 [23 other qubes of the test system, list trimmed]

### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- qubesd journal since the call:
===== backup B immutable | 2026-12-14T04:53:33.974Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T04:53:36.793Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk dom0

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     11.4 MiB |
------------------+--------------+--------------+
      Total size: |                    11.4 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 [23 other qubes of the test system, list trimmed]

### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 4868
drwxr-xr-x 2 user root    4096 Dec 14 04:53 .
drwxrwxrwt 8 root root    4096 Dec 14 04:53 ..
-rw-r--r-- 1 root root 4976640 Dec 14 04:54 qubes-2026-12-14T045338
--- qubesd journal since the call:
===== restore B immutable | 2026-12-14T04:54:16.269Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T04:54:17.475Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk/qubes-2026-12-14T045338
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
app: NOTE: The archived dom0 home directory will be restored to a new directory 'home-restore-<current-time>' created inside the dom0 home directory. Restored files should be copied or moved out of the new directory before using them.
qubesadmin.backup: -> Restoring dom0...
qubesadmin.backup: Extracting data: 11.4 MiB to restore
The following VMs are included in the backup:

------+---------+----------+-----------+-------+
 name |    type | template |     netvm | label |
------+---------+----------+-----------+-------+
 dom0 | AdminVM |      n/a | (default) | black |

qubesadmin.backup: Restoring home of user 'user' to 'home-restore-2026-12-14-045442' directory...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
new restore dir: /home/user/home-restore-2026-12-14-045442
--- restored copies (owner:group mode type name):
user:user 644 regular file '/home/user/home-restore-2026-12-14-045442/dom0-home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/home-restore-2026-12-14-045442/dom0-home/user/r8867-link' -> 'r8867-ordinary.txt'
user:user 600 regular file '/home/user/home-restore-2026-12-14-045442/dom0-home/user/r8867-root-owned.txt'
user:user 755 directory '/home/user/home-restore-2026-12-14-045442/dom0-home/user/r8867-root-dir'
user:user 644 regular file '/home/user/home-restore-2026-12-14-045442/dom0-home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/home-restore-2026-12-14-045442/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
--- content check (original vs restored):
same: r8867-ordinary.txt
same: r8867-root-owned.txt
same: r8867-root-dir/inner.txt
--------------e------- /home/user/home-restore-2026-12-14-045442/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
--- files in the restored tree not owned by user:
(end)
===== backup B root-owned | 2026-12-14T04:55:05.372Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
### 2026-12-14T04:55:06.590Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk dom0

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)

Making a backup... (progress lines trimmed)
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             dom0 |    User home |     11.4 MiB |
------------------+--------------+--------------+
      Total size: |                    11.4 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 [23 other qubes of the test system, list trimmed]

### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
stat: cannot statx '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
total 4868
drwxr-xr-x 2 user root    4096 Dec 14 04:55 .
drwxrwxrwt 8 root root    4096 Dec 14 04:53 ..
-rw-r--r-- 1 root root 4976640 Dec 14 04:55 qubes-2026-12-14T045508
--- qubesd journal since the call:
===== restore B root-owned | 2026-12-14T04:55:29.787Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T04:55:32.601Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk/qubes-2026-12-14T045508
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
app: NOTE: The archived dom0 home directory will be restored to a new directory 'home-restore-<current-time>' created inside the dom0 home directory. Restored files should be copied or moved out of the new directory before using them.
qubesadmin.backup: -> Restoring dom0...
qubesadmin.backup: Extracting data: 11.4 MiB to restore
The following VMs are included in the backup:

------+---------+----------+-----------+-------+
 name |    type | template |     netvm | label |
------+---------+----------+-----------+-------+
 dom0 | AdminVM |      n/a | (default) | black |

qubesadmin.backup: Restoring home of user 'user' to 'home-restore-2026-12-14-045545' directory...
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
new restore dir: /home/user/home-restore-2026-12-14-045545
--- restored copies (owner:group mode type name):
user:user 644 regular file '/home/user/home-restore-2026-12-14-045545/dom0-home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/home-restore-2026-12-14-045545/dom0-home/user/r8867-link' -> 'r8867-ordinary.txt'
user:user 600 regular file '/home/user/home-restore-2026-12-14-045545/dom0-home/user/r8867-root-owned.txt'
user:user 755 directory '/home/user/home-restore-2026-12-14-045545/dom0-home/user/r8867-root-dir'
user:user 644 regular file '/home/user/home-restore-2026-12-14-045545/dom0-home/user/r8867-root-dir/inner.txt'
stat: cannot statx '/home/user/home-restore-2026-12-14-045545/dom0-home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc': No such file or directory
--- content check (original vs restored):
same: r8867-ordinary.txt
same: r8867-root-owned.txt
same: r8867-root-dir/inner.txt
--- files in the restored tree not owned by user:
(end)
===== nodom0 B | 2026-12-14T04:55:53.435Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
### 2026-12-14T04:55:54.387Z $ qvm-create -l red e2e-reply8867-vm
### exit=0
### 2026-12-14T04:56:19.291Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk e2e-reply8867-vm
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
 e2e-reply8867-vm |           VM |            0 |
------------------+--------------+--------------+
      Total size: |                           0 |
------------------+--------------+--------------+
VMs not selected for backup:
 [24 other qubes of the test system, list trimmed]

### exit=0
total 48
drwxr-xr-x 2 user root  4096 Dec 14 04:56 .
drwxrwxrwt 8 root root  4096 Dec 14 04:56 ..
-rw-r--r-- 1 root root 40960 Dec 14 04:57 qubes-2026-12-14T045621
### 2026-12-14T04:57:03.495Z $ qvm-remove -f e2e-reply8867-vm
### exit=0
### 2026-12-14T04:58:10.129Z [as user] $ timeout 900 qvm-backup-restore --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk/qubes-2026-12-14T045621
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring e2e-reply8867-vm...
qubesadmin.backup: Extracting data: 0 to restore
The following VMs are included in the backup:

------------------+-------+----------------+-----------+-------+
             name |  type |       template |     netvm | label |
------------------+-------+----------------+-----------+-------+
 e2e-reply8867-vm | AppVM | fedora-44-xfce | (default) |   red |

qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
### exit=0
### 2026-12-14T04:58:43.323Z $ qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL e2e-reply8867-vm
e2e-reply8867-vm|AppVM|fedora-44-xfce|red
### exit=0
### 2026-12-14T04:58:43.939Z $ qvm-remove -f e2e-reply8867-vm
### exit=0
```

</details>

<details><summary>Fix reverted: signed stock 4.3.53 reinstalled</summary>

```
===== swap stock 2026-12-14T05:13:39.937Z host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129
### 2026-12-14T05:13:40.156Z $ sha256sum /root/test-8867/qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch.rpm /root/test-8867/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
fa8b8aeec7fa9889456a3267eff1c4bb514ba19dd0f4a8e06dc184ece4f72cd2  /root/test-8867/qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch.rpm
a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6  /root/test-8867/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
### exit=0
### 2026-12-14T05:13:40.213Z $ rpm -K /root/test-8867/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
/root/test-8867/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
### exit=0
### 2026-12-14T05:13:40.344Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch
### exit=0
### 2026-12-14T05:13:40.392Z $ rpm -Uvh --oldpackage /root/test-8867/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fix8867.fc41 ########################################
### exit=0
### 2026-12-14T05:14:13.381Z $ rpm -q qubes-core-dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
### exit=0
### 2026-12-14T05:14:13.749Z $ sh -c rpm -V qubes-core-dom0; echo rpm-V-exit=$?
.M.......    /var/run/qubes
rpm-V-exit=1
### exit=0
### 2026-12-14T05:14:15.452Z $ sha256sum /usr/lib/python3.13/site-packages/qubes/backup.py
f2c38795b81b2d55574b30300e31e0e759fb1003aea824659271130c00fb63b2  /usr/lib/python3.13/site-packages/qubes/backup.py
### exit=0
### 2026-12-14T05:14:15.855Z $ python3 -c import qubes.backup, inspect; print("Backup.get_files_to_backup runs chown:", "chown" in inspect.getsource(qubes.backup.Backup.get_files_to_backup))
Backup.get_files_to_backup runs chown: True
### exit=0
### 2026-12-14T05:14:16.922Z $ systemctl restart qubesd
### exit=0
### 2026-12-14T05:14:29.163Z $ systemctl is-active qubesd
active
### exit=0
### 2026-12-14T05:14:29.576Z $ tail -3 /root/e2e/SWAP.log
2026-12-14T04:50:48Z test-8867 START qubes-core-dom0 4.3.53-1.fc41 -> 4.3.53-1.fix8867.fc41 (QubesOS/qubes-issues#8867 test; revert to the signed stock package)
2026-12-14T05:14:11Z test-8867 END qubes-core-dom0 back to qubes-core-dom0-4.3.53-1.fc41.noarch
### exit=0
===== info C | 2026-12-14T05:14:48.262Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T05:14:49.304Z [as user] $ python3 /var/tmp/r8867-info_as_manager.py
QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
-> the backup wizard shows: "Failed to get backup summary: insufficient permissions"
### exit=0
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
user:root 600 regular file '/home/user/r8867-root-owned.txt'
user:root 755 directory '/home/user/r8867-root-dir'
user:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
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
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
===== backup C immutable | 2026-12-14T05:15:03.913Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
--- before:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
root:root 600 regular file '/home/user/r8867-root-owned.txt'
root:root 755 directory '/home/user/r8867-root-dir'
root:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
### 2026-12-14T05:15:05.006Z [as user] $ timeout 900 qvm-backup --yes --passphrase-file /var/tmp/r8867-pass.txt /var/tmp/r8867-bk dom0

Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.

Backup error: Got empty response from qubesd. See journalctl in dom0 for details.
Skipping error as summary is not required to execute backup

### exit=1
--- after:
--- files in /home/user (owner:group mode type name):
user:user 644 regular file '/home/user/r8867-ordinary.txt'
user:user 777 symbolic link '/home/user/r8867-link' -> 'r8867-ordinary.txt'
user:root 600 regular file '/home/user/r8867-root-owned.txt'
user:root 755 directory '/home/user/r8867-root-dir'
user:root 644 regular file '/home/user/r8867-root-dir/inner.txt'
user:user 644 regular file '/home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
total 8
drwxr-xr-x 2 user root 4096 Dec 14 04:59 .
drwxrwxrwt 8 root root 4096 Dec 14 05:14 ..
--- qubesd journal since the call:
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Info' dest=b'dom0' arg=b'backup-run-21714' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
    root : PWD=/ ; USER=root ; COMMAND=/usr/bin/chown -R user /home/user
pam_unix(sudo:session): session opened for user root(uid=0) by (uid=0)
pam_unix(sudo:session): session closed for user root
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.backup.Execute' dest=b'dom0' arg=b'backup-run-21714' len(untrusted_payload)=0
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/qubes/api/__init__.py", line 339, in respond
    response = await self.mgmt.execute(
--
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
===== restore C immutable | 2026-12-14T05:15:12.192Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
no backup file to restore
```

</details>

<details><summary>Integration tests in all three arms, and test_102 with restore's own chown disabled</summary>

```
===== integ A | 2026-12-14T04:44:02.967Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
scenario fixture removed (the integration tests make their own files)
### 2026-12-14T04:44:03.450Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T04:44:04.068Z $ env HOME=/root timeout 3600 python3 /root/test-8867/run_integ.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
test_integ_backup_8867/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
test_integ_backup_8867/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
test_integ_backup_8867/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup, see ... chown: changing ownership of '/home/user/test-inst-immutable': Operation not permitted
ERROR
======================================================================
ERROR: test_integ_backup_8867/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup, see
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 650, in test_103_backup_dom0_immutable_file
    restored_home = self.backup_restore_dom0_home()
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 619, in backup_restore_dom0_home
    self.make_backup([self.app.domains[0]])
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 205, in make_backup
    backup = qubes.backup.Backup(
        self.app, vms, target_dir=target, **kwargs
    )
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 399, in __init__
    self._files_to_backup = self.get_files_to_backup()
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 469, in get_files_to_backup
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
======================================================================
FAIL: test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 633, in test_102_backup_dom0_root_owned_file
    self.assertEqual(os.stat(path).st_uid, 0)
AssertionError: 1000 != 0
----------------------------------------------------------------------
Ran 4 tests in 75.542s
FAILED (failures=1, errors=1)
CalledProcessError(['sudo', 'chown', '-R', 'user', '/home/user']): stderr=None
### exit=1
### 2026-12-14T04:45:20.391Z $ systemctl start qubesd
### exit=0
### 2026-12-14T04:45:24.458Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
===== integ B | 2026-12-14T04:59:38.588Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
scenario fixture removed (the integration tests make their own files)
### 2026-12-14T04:59:38.745Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T04:59:39.006Z $ env HOME=/root timeout 3600 python3 /root/test-8867/run_integ.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
test_integ_backup_8867/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
test_integ_backup_8867/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user ... tar: user/.cache/at-spi/bus: socket ignored
ok
test_integ_backup_8867/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup, see ... tar: user/.cache/at-spi/bus: socket ignored
ok
----------------------------------------------------------------------
Ran 4 tests in 81.094s
OK
### exit=0
### 2026-12-14T05:01:01.155Z $ systemctl start qubesd
### exit=0
### 2026-12-14T05:01:06.485Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
===== mutant | 2026-12-14T05:01:09.572Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch | backup.py sha256 9341cea140183b53
scenario fixture removed (the integration tests make their own files)
### 2026-12-14T05:01:09.872Z $ sha256sum /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
### exit=0
mutant applied: restore no longer chowns home-restore-*
### 2026-12-14T05:01:09.942Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T05:01:10.155Z $ env HOME=/root timeout 1800 python3 /root/test-8867/run_integ.py test_102_backup_dom0_root_owned_file
test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
======================================================================
FAIL: test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 635, in test_102_backup_dom0_root_owned_file
    self.assertEqual(
        os.stat(restored).st_uid, pwd.getpwnam(local_user).pw_uid
    )
AssertionError: 0 != 1000
----------------------------------------------------------------------
Ran 1 test in 26.752s
FAILED (failures=1)
### exit=1
### 2026-12-14T05:01:37.688Z $ sha256sum /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
def0772a5f20b98eab6703fd5feb4bfd53195d22be404edeed21490ada3f2956  /usr/lib/python3.13/site-packages/qubesadmin/backup/restore.py
### exit=0
### 2026-12-14T05:01:37.727Z $ sh -c rpm -V python3-qubesadmin; echo rpm-V-exit=$?
S.5....T.    /usr/lib/python3.13/site-packages/qubesadmin/backup/__pycache__/restore.cpython-313.pyc
rpm-V-exit=1
### exit=0
### 2026-12-14T05:01:38.299Z $ systemctl start qubesd
### exit=0
### 2026-12-14T05:01:42.686Z $ systemctl is-active qubesd
active
### exit=0
===== integ C | 2026-12-14T05:16:17.535Z | host=dom0 boot_id=09b6c594-1984-48ef-bcc9-2797a695d129 | qubes-core-dom0-4.3.53-1.fc41.noarch | backup.py sha256 f2c38795b81b2d55
scenario fixture removed (the integration tests make their own files)
### 2026-12-14T05:16:18.123Z $ systemctl stop qubesd
### exit=0
### 2026-12-14T05:16:19.562Z $ env HOME=/root timeout 3600 python3 /root/test-8867/run_integ.py test_100_backup_dom0_no_restore test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file
test_integ_backup_8867/TC_00_Backup/test_100_backup_dom0_no_restore ... tar: user/.cache/at-spi/bus: socket ignored
ok
test_integ_backup_8867/TC_00_Backup/test_101_backup_dom0_to_dom0_home ... ok
test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user ... tar: user/.cache/at-spi/bus: socket ignored
FAIL
test_integ_backup_8867/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup, see ... chown: changing ownership of '/home/user/test-inst-immutable': Operation not permitted
ERROR
======================================================================
ERROR: test_integ_backup_8867/TC_00_Backup/test_103_backup_dom0_immutable_file
Immutable file in dom0 home does not break backup, see
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 650, in test_103_backup_dom0_immutable_file
    restored_home = self.backup_restore_dom0_home()
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 619, in backup_restore_dom0_home
    self.make_backup([self.app.domains[0]])
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 205, in make_backup
    backup = qubes.backup.Backup(
        self.app, vms, target_dir=target, **kwargs
    )
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 399, in __init__
    self._files_to_backup = self.get_files_to_backup()
  File "/usr/lib/python3.13/site-packages/qubes/backup.py", line 469, in get_files_to_backup
    subprocess.check_call(["sudo", "chown", "-R", local_user, home_dir])
  File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
    raise CalledProcessError(retcode, cmd)
subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
======================================================================
FAIL: test_integ_backup_8867/TC_00_Backup/test_102_backup_dom0_root_owned_file
Root-owned file in dom0 home is restored as owned by the user
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/usr/lib64/python3.13/contextlib.py", line 85, in inner
    return func(*args, **kwds)
  File "/root/test-8867/tests/test_integ_backup_8867.py", line 633, in test_102_backup_dom0_root_owned_file
    self.assertEqual(os.stat(path).st_uid, 0)
AssertionError: 1000 != 0
----------------------------------------------------------------------
Ran 4 tests in 76.330s
FAILED (failures=1, errors=1)
CalledProcessError(['sudo', 'chown', '-R', 'user', '/home/user']): stderr=None
### exit=1
### 2026-12-14T05:17:37.552Z $ systemctl start qubesd
### exit=0
### 2026-12-14T05:17:41.685Z $ systemctl is-active qubesd
active
### exit=0
--- leftovers:
ls: cannot access '/home/user/home-restore-*': No such file or directory
ls: cannot access '/home/user/test-inst-*': No such file or directory
ls: cannot access '/var/tmp/test-backup': No such file or directory
```

</details>

<details><summary>Unit tests and lint</summary>

Fedora container with the packages of the repo's CI jobs. The runs used an earlier commit with the same tree as this PR's commit (only the message changed): the new tests with `qubes/backup.py` from `main`, with this change, and with the `backup.py` hunk reverted.

```
######## ARM before: tests from 1261a8b885ade74bdc5c7e277debd95cc8edc3b4, qubes/backup.py sha256 88c5947a00b5b13e
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
E           Calls: [call(['sudo', 'chown', '-R', 'user', '/tmp/tmpb00zxu8v'])].
SUBFAILED(dest_path='/var/tmp') qubes/tests/api_admin.py::TC_00_VMs::test_613_backup_info_dom0_to_dom0_home
1 failed, 27 passed, 288 deselected, 208 warnings, 1 subtests passed in 7.87s
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
E           Calls: [call(['sudo', 'chown', '-R', 'user', '/tmp/tmpoadww3ni'])].
1 failed, 1 passed, 303 deselected, 1 subtests passed in 0.75s
######## ARM after: tests from 1261a8b885ade74bdc5c7e277debd95cc8edc3b4, qubes/backup.py sha256 93d60c17a1587d21
27 passed, 288 deselected, 208 warnings, 2 subtests passed in 5.11s
1 passed, 303 deselected, 2 subtests passed in 0.77s
######## ARM revert: tests from 1261a8b885ade74bdc5c7e277debd95cc8edc3b4, qubes/backup.py sha256 88c5947a00b5b13e
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
E           Calls: [call(['sudo', 'chown', '-R', 'user', '/tmp/tmpm5f9qvk_'])].
SUBFAILED(dest_path='/var/tmp') qubes/tests/api_admin.py::TC_00_VMs::test_613_backup_info_dom0_to_dom0_home
1 failed, 27 passed, 288 deselected, 208 warnings, 1 subtests passed in 4.85s
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
E           Calls: [call(['sudo', 'chown', '-R', 'user', '/tmp/tmp5dq4qw10'])].
1 failed, 1 passed, 303 deselected, 1 subtests passed in 0.94s
== black black, 26.5.1 (compiled: no)
3 files would be left unchanged.
black exit 0
== pylint pylint 4.0.10
Your code has been rated at 10.00/10
pylint exit 0
27 passed, 288 deselected, 208 warnings, 2 subtests passed in 6.01s
```

</details>

Not tested: real hardware (the lab is nested, and nothing here depends on timing), a backup to a qube with dom0 included (the changed code runs before the destination is used), the Qubes Manager restore wizard (it uses the same `_handle_dom0()` as `qvm-backup-restore`), Qubes OS 4.2, and openQA itself. The new integration tests ran in the lab's dom0 the way openQA runs them.

Fixes QubesOS/qubes-issues#8867

Written with AI assistance.
