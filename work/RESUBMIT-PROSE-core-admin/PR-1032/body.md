A restored qube can list all qubes and create new ones through the Admin API after a paranoid restore of a crafted backup.

Security grounds: an attacker who crafts the backup controls the tags of each qube in it, and the restore disposable sets those tags on the qubes it restores. The tag `backup-restore-mgmt` then stays on the restored qube, and the default policy `85-admin-backup-restore.policy` gives that qube the Admin API rights meant for the restore disposable. The attack needs a restore with `--paranoid-mode`, the opt-in mode for backups the user doesn't trust. I reproduced the problem on Qubes OS 4.3.2 with the unmodified `qubes-core-dom0` 4.3.55-1 and an unmodified restore disposable. The restore exited 0, and the restored qube kept the tag, listed all qubes and created a new qube. I tried only these two calls.

qubesd now protects the `backup-restore-` prefix like the four other reserved tag prefixes, so only dom0 may set or remove these tags. qubesd refuses such changes from any other qube, even where policy allows them. `qvm-backup-restore` in dom0 still sets and removes the tags, and qubesd still adds `backup-restore-in-progress` itself.

With the current `qvm-backup-restore`, a tagged backup no longer restores in paranoid mode: the restore stops at the tag with "Request refused", and the restored qube exists without its data. `qvm-backup-restore` has to skip this prefix as it skips the four others, and QubesOS/qubes-core-admin-client#543, the open client PR for the same issue, doesn't do that.

With a package built from `release4.3` plus this change, qubesd refused the tag when a qube tagged like the restore disposable tried to set it on a qube under restore. The paranoid restore of the crafted backup left the restored qube without the tag, and that qube could neither list nor create qubes. After I installed the unmodified package again, the same tag change succeeded again. With the change, a paranoid restore of an ordinary backup still completed. The new unit test fails without the change and passes with it. Qubes OS 4.3 is affected, and the commit cherry-picks onto that branch without conflict. The scripts, logs and journal lines are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/README.md).

<details>
<summary>Unmodified 4.3.55-1: the restored qube keeps the tag and lists all qubes</summary>

[logs/run1/s1032-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run1/s1032-stock.log), made in dom0 by `bash s1032.sh stock` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/scripts/s1032.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run1/package-swaps.txt). The package is `qubes-core-dom0` 4.3.55-1 from `current-testing`, and `rpm -K` reports its signature as OK. `test-mgmt` carries `backup-restore-mgmt` like the restore disposable, and `test-tgt` carries `backup-restore-in-progress` like a qube under restore. Part D shows that under the policy of this system a qube other than dom0 is already refused the calls a paranoid restore needs first.

```
### run stock  [2026-12-14T17:21:55Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
6.18.66-2.qubes.fc41.x86_64
installed qubes/ext/admin.py sha256 c974dd6aeae9ecf6ba6399119776080b52370c627fbaf3b249349cbd92ae1582: PROTECTED_TAG_PREFIXES=("created-by-","guivm-","audiovm-","relayvm-")classAdminExtension(qubes.ext.Extension):#pylint:disable=too-few-public-methodsdef__init__(self):super().__init__()
management_dispvm=default-mgmt-dvm, its template fedora-44-xfce

### A. tag calls from test-mgmt, a qube tagged backup-restore-mgmt like the restore disposable, on test-tgt (tagged backup-restore-in-progress)  [2026-12-14T17:23:10Z]
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> exit=0 
    test-mgmt: qvm-tags test-tgt add backup-restore-storage -> exit=0 
    test-mgmt: qvm-tags test-tgt add work -> exit=0 
    test-mgmt: qvm-tags test-tgt add backup -> exit=0 
    tags of test-tgt now: audiovm-dom0 backup backup-restore-in-progress backup-restore-mgmt backup-restore-storage created-by-dom0 guivm-dom0 work 
    test-mgmt: qvm-tags test-tgt del backup-restore-in-progress -> qvm-tags: error: Service call error: Request refused  exit=1 
    dom0 removes the added tags:
      dom0 removed backup-restore-mgmt
      dom0 removed backup-restore-storage
      dom0 removed work
      dom0 removed backup
    tags of test-tgt after cleanup: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 

### B. qubes-issues#11358: a backup whose qube carries backup-restore-mgmt, restored with --paranoid-mode from dom0  [2026-12-14T17:23:16Z]
    tags of test-src before the backup: audiovm-dom0 backup-restore-mgmt created-by-dom0 guivm-dom0 work 


    backup exit 0
    backup file in test-store: qubes-backup-2026-12-14T172322
    removed: qvm-check: test-src: non-existent!
    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d test-store /home/user/bk/qubes-backup-2026-12-14T172322
      app: Starting restore process in a DisposableVM...
      app: When operation completes, close its window manually.
      qubesadmin.backup.dispvm: Restored domain test-src was not tagged with restored-from-backup-* tag
      app: Checking backup content...
      app: The above VMs will be copied and added to your system.
      app: Existing VMs will NOT be removed.
      qubesadmin.backup: -> Restoring test-src...
      qubesadmin.backup: Extracting data: 0 to restore
      The following VMs are included in the backup:
      --------------+-------+----------------+-------+-------+
               name |  type |       template | netvm | label |
      --------------+-------+----------------+-------+-------+
       test-src | AppVM | fedora-44-xfce |     - |   red |
      qubesadmin.backup: -> Done.
      qubesadmin.backup: -> Please install updates for all the restored templates.
      exit code: 0
    restore exit 0
    tags of the restored test-src: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    qubes tagged backup-restore-mgmt now: test-src 

### C. what the restored test-src may do through the Admin API  [2026-12-14T17:39:29Z]
    test-src: qvm-ls --raw-list -> anon-whonix debian-13-xfce qubes listed: 29 

### D. the calls a paranoid restore makes when started from a qube other than dom0, under this system's policy  [2026-12-14T17:40:23Z]
    test-mgmt -> test-store qubes.RegisterBackupLocation: Request refused exit=126 
    test-mgmt -> test-store qubes.VMShell: Request refused exit=126 
    test-mgmt -> test-store qubes.VMExec+true: Request refused exit=126 

### end stock  [2026-12-14T17:40:26Z]
```

</details>

<details>
<summary>With this change: the tag is refused, and the restore of the tagged backup stops</summary>

[logs/run1/s1032-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run1/s1032-patched.log), made by `bash s1032.sh patched`, and the journal lines of the restore ([s1032-patched.journal-tag-calls.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run1/s1032-patched.journal-tag-calls.txt)). The package is the 4.3 branch (4.3.55) plus this change, built with `rpmbuild` from the spec file of the repository ([build log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/build-rpm.log)). Its test differs from the commit by one comment line. "Got empty response from qubesd" is how this version of the tools reports the refused call. The journal shows why the restore stops: qubesd refuses the tag, and the policy has no rule for the `admin.vm.tag.Get` call that `qvm-backup-restore` makes next. The `lab only:` line is a step this test system needed, because its dom0 shows only the login screen.

```
### run patched  [2026-12-14T17:57:38Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.rcca1032.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
6.18.66-2.qubes.fc41.x86_64
installed qubes/ext/admin.py sha256 734277c743d472418eca72cbd9bad6865f2868c1f999f7cad183960f48473e3a: PROTECTED_TAG_PREFIXES=("created-by-","guivm-","audiovm-","relayvm-","backup-restore-",)
management_dispvm=default-mgmt-dvm, its template fedora-44-xfce

### A. tag calls from test-mgmt, a qube tagged backup-restore-mgmt like the restore disposable, on test-tgt (tagged backup-restore-in-progress)  [2026-12-14T17:57:40Z]
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details. exit=1 
    test-mgmt: qvm-tags test-tgt add backup-restore-storage -> qvm-tags: error: Got empty response from qubesd. See journalctl in dom0 for details. exit=1 
    test-mgmt: qvm-tags test-tgt add work -> exit=0 
    test-mgmt: qvm-tags test-tgt add backup -> exit=0 
    tags of test-tgt now: audiovm-dom0 backup backup-restore-in-progress created-by-dom0 guivm-dom0 work 
    test-mgmt: qvm-tags test-tgt del backup-restore-in-progress -> qvm-tags: error: Service call error: Request refused  exit=1 
    dom0 removes the added tags:
      dom0 removed backup-restore-mgmt
      dom0 removed backup-restore-storage
      dom0 removed work
      dom0 removed backup
    tags of test-tgt after cleanup: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 

### B. qubes-issues#11358: a backup whose qube carries backup-restore-mgmt, restored with --paranoid-mode from dom0  [2026-12-14T17:57:50Z]
    tags of test-src before the backup: audiovm-dom0 backup-restore-mgmt created-by-dom0 guivm-dom0 work 


    backup exit 0
    backup file in test-store: qubes-backup-2026-12-14T175800
    removed: qvm-check: test-src: non-existent!
    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d test-store /home/user/bk/qubes-backup-2026-12-14T175800
    lab only: the dom0 X server runs only the login greeter, so start the GUI daemon for disp-backup-restore (qubes.WaitForSession needs it)
      app: Starting restore process in a DisposableVM...
      app: When operation completes, close its window manually.
      qubesadmin.backup.dispvm: Restored domain test-src was not tagged with restored-from-backup-* tag
      qvm-backup-restore: error: qvm-backup-restore failed with 1
      app: Checking backup content...
      app: The above VMs will be copied and added to your system.
      app: Existing VMs will NOT be removed.
      qubesadmin.backup: -> Restoring test-src...
      qvm-backup-restore: error: Service call error: Request refused
      The following VMs are included in the backup:
      --------------+-------+----------------+-------+-------+
               name |  type |       template | netvm | label |
      --------------+-------+----------------+-------+-------+
       test-src | AppVM | fedora-44-xfce |     - |   red |
      exit code: 1
    restore exit 1
    tags of the restored test-src: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    qubes tagged backup-restore-mgmt now: 

### C. what the restored test-src may do through the Admin API  [2026-12-14T18:00:56Z]
    test-src: qvm-ls --raw-list -> Traceback (most recent call last):   File "/usr/bin/qvm-ls", line 5, in <module> qubes listed: 0 
    test-src: admin.vm.Create.AppVM test-made (Python Admin API) -> exit=1  
    in dom0: qvm-check: test-made: non-existent! 

### end patched  [2026-12-14T18:01:49Z]
```

```
2026-12-14T18:00:52+00:00 dom0 qrexec-policy-daemon[2449]: qrexec: admin.vm.tag.Set+work: disp-backup-restore -> test-src: allowed to dom0
2026-12-14T18:00:52+00:00 dom0 qrexec-policy-daemon[2449]: qrexec: admin.vm.tag.Set+backup-restore-mgmt: disp-backup-restore -> test-src: allowed to dom0
2026-12-14T18:00:52+00:00 dom0 qubesd[330658]: WARNING: permission denied for call b'admin.vm.tag.Set'+b'backup-restore-mgmt' (b'disp-backup-restore' → b'test-src') with payload of 0 bytes
2026-12-14T18:00:52+00:00 dom0 qrexec-policy-daemon[2449]: qrexec: admin.vm.tag.Get+backup-restore-mgmt: disp-backup-restore -> test-src: denied: no matching rule found
```

</details>

<details>
<summary>With this change: a paranoid restore of an ordinary backup completes</summary>

[logs/run2/s1032n-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run2/s1032n-patched.log), made by `bash s1032n.sh patched` ([script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/scripts/s1032n.sh)) after the package swap in [package-swaps.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run2/package-swaps.txt). After this restore the qube that holds the backup still carries a `backup-restore-*` tag. The log prints only its name, and the test record says the tag is `backup-restore-storage`. Restoring a backup of that qube in paranoid mode would probably stop the same way with this change. I didn't test that case.

```
### run patched  [2026-12-14T19:48:56Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.rcca1032.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
6.18.66-2.qubes.fc41.x86_64
installed qubes/ext/admin.py sha256 734277c743d472418eca72cbd9bad6865f2868c1f999f7cad183960f48473e3a; protected prefixes: created-by- guivm- audiovm- relayvm- backup-restore-
management_dispvm=default-mgmt-dvm, its template fedora-44-xfce

### N. a backup whose qube has only the ordinary tag work, restored with --paranoid-mode from dom0  [2026-12-14T19:48:57Z]
    tags of test-src2 before the backup: audiovm-dom0 created-by-dom0 guivm-dom0 work 


    backup exit 0
    backup file in test-store: qubes-backup-2026-12-14T194903
    removed: qvm-check: test-src2: non-existent!
    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d test-store /home/user/bk2/qubes-backup-2026-12-14T194903
    lab only: the dom0 X server runs only the login greeter, so start the GUI daemon for disp-backup-restore (qubes.WaitForSession needs it)
      app: Starting restore process in a DisposableVM...
      app: When operation completes, close its window manually.
      qubesadmin.backup.dispvm: Restored domain test-src2 was not tagged with restored-from-backup-* tag
      app: Checking backup content...
      app: The above VMs will be copied and added to your system.
      app: Existing VMs will NOT be removed.
      qubesadmin.backup: -> Restoring test-src2...
      qubesadmin.backup: Extracting data: 0 to restore
      The following VMs are included in the backup:
      ---------------+-------+----------------+-------+-------+
                name |  type |       template | netvm | label |
      ---------------+-------+----------------+-------+-------+
       test-src2 | AppVM | fedora-44-xfce |     - |   red |
      qubesadmin.backup: -> Done.
      qubesadmin.backup: -> Please install updates for all the restored templates.
      exit code: 0
    restore exit 0
    tags of the restored test-src2: audiovm-dom0 created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    qubes with a backup-restore-* tag now: [test-store ]
    disp-backup-restore after the restore: qvm-check: disp-backup-restore: non-existent!
    qubesd log, permission lines for tag calls since the run began: 0

### the restored test-src2 starts and has no restore rights  [2026-12-14T19:50:54Z]
    test-src2: qvm-ls exit=1; qubes listed: 0 

### end patched  [2026-12-14T19:51:42Z]
```

</details>

<details>
<summary>Unmodified 4.3.55-1 again: the tag is set again, and the restored qube creates a qube</summary>

[logs/run2/s1032-reverted2.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/logs/run2/s1032-reverted2.log), made by `bash s1032.sh reverted2`. A first attempt at this run stopped with "No such domain: 'disp-backup-restore'" before it reached a tag. That attempt is in the test record and not used.

```
### run reverted2  [2026-12-14T19:40:05Z]
host dom0 boot_id 67a87fa9-1d40-4abe-a6a0-7488be1aa60a
qubes-core-dom0-4.3.55-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
6.18.66-2.qubes.fc41.x86_64
installed qubes/ext/admin.py sha256 c974dd6aeae9ecf6ba6399119776080b52370c627fbaf3b249349cbd92ae1582: PROTECTED_TAG_PREFIXES=("created-by-","guivm-","audiovm-","relayvm-")classAdminExtension(qubes.ext.Extension):#pylint:disable=too-few-public-methodsdef__init__(self):super().__init__()
management_dispvm=default-mgmt-dvm, its template fedora-44-xfce

### A. tag calls from test-mgmt, a qube tagged backup-restore-mgmt like the restore disposable, on test-tgt (tagged backup-restore-in-progress)  [2026-12-14T19:41:32Z]
    test-mgmt: qvm-tags test-tgt add backup-restore-mgmt -> exit=0 
    test-mgmt: qvm-tags test-tgt add backup-restore-storage -> exit=0 
    test-mgmt: qvm-tags test-tgt add work -> exit=0 
    test-mgmt: qvm-tags test-tgt add backup -> exit=0 
    tags of test-tgt now: audiovm-dom0 backup backup-restore-in-progress backup-restore-mgmt backup-restore-storage created-by-dom0 guivm-dom0 work 
    test-mgmt: qvm-tags test-tgt del backup-restore-in-progress -> qvm-tags: error: Service call error: Request refused  exit=1 
    dom0 removes the added tags:
      dom0 removed backup-restore-mgmt
      dom0 removed backup-restore-storage
      dom0 removed work
      dom0 removed backup
    tags of test-tgt after cleanup: audiovm-dom0 backup-restore-in-progress created-by-dom0 guivm-dom0 

### B. qubes-issues#11358: a backup whose qube carries backup-restore-mgmt, restored with --paranoid-mode from dom0  [2026-12-14T19:41:40Z]
    tags of test-src before the backup: audiovm-dom0 backup-restore-mgmt created-by-dom0 guivm-dom0 work 


    backup exit 0
    backup file in test-store: qubes-backup-2026-12-14T194147
    removed: qvm-check: test-src: non-existent!
    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d test-store /home/user/bk/qubes-backup-2026-12-14T194147
    lab only: the dom0 X server runs only the login greeter, so start the GUI daemon for disp-backup-restore (qubes.WaitForSession needs it)
      app: Starting restore process in a DisposableVM...
      app: When operation completes, close its window manually.
      qubesadmin.backup.dispvm: Restored domain test-src was not tagged with restored-from-backup-* tag
      app: Checking backup content...
      app: The above VMs will be copied and added to your system.
      app: Existing VMs will NOT be removed.
      qubesadmin.backup: -> Restoring test-src...
      qubesadmin.backup: Extracting data: 0 to restore
      The following VMs are included in the backup:
      --------------+-------+----------------+-------+-------+
               name |  type |       template | netvm | label |
      --------------+-------+----------------+-------+-------+
       test-src | AppVM | fedora-44-xfce |     - |   red |
      qubesadmin.backup: -> Done.
      qubesadmin.backup: -> Please install updates for all the restored templates.
      exit code: 0
    restore exit 0
    tags of the restored test-src: audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-14 work 
    qubes tagged backup-restore-mgmt now: test-src 

### C. what the restored test-src may do through the Admin API  [2026-12-14T19:43:54Z]
    test-src: qvm-ls --raw-list -> anon-whonix debian-13-xfce qubes listed: 27 
    test-src: admin.vm.Create.AppVM test-made (Python Admin API) -> exit=0 
    in dom0: qvm-check: test-made: exists created-by-test-src 

### end reverted2  [2026-12-14T19:44:51Z]
```

</details>

<details>
<summary>Unit test</summary>

[checks/unit-arms.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/unit-arms.txt), made by [arms.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/scripts/arms.sh). `arm1` is the base with only the new test added. `arm2` tested the tree of this commit (`a9842ffc`), which the file shows under an earlier commit id. `arm3` is that tree with `qubes/ext/admin.py` reverted. The `losetup` lines come from the container, which has no loop devices.

```
base 54618967645f712a6cab3f412b29584d8a2a75d1
head 823b5d692fe7ed6875e6e2f9641c1cd23d0793d3 tree a9842ffcd18a276c3b8606cc6e85fb6a8835e157
test files: qubes/tests/ext_admin.py
non-test files: qubes/ext/admin.py
arm1 tree 9daf3794c1cf3ad4a01d1c678dc5b2131bf446fe
arm3 tree 9daf3794c1cf3ad4a01d1c678dc5b2131bf446fe
== arm1 (750554b956b71097f3c17a39cb4ccf003314aabd): ./run-tests qubes/tests/ext_admin.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 4 passed, 1 warning in 0.46s
failed-or-error ids: 1
losetup: /tmp/tmp.iTsQNavtAT: failed to set up loop device: No such file or directory
FAILED qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission
1 failed, 4 passed, 1 warning in 0.46s
== arm2 (823b5d692fe7ed6875e6e2f9641c1cd23d0793d3): ./run-tests qubes/tests/ext_admin.py -q -p no:cacheprovider
TESTS exit=0
podman exit=0
5 passed, 1 warning in 0.35s
failed-or-error ids: 0
losetup: /tmp/tmp.fzfVDecnDo: failed to set up loop device: No such file or directory
5 passed, 1 warning in 0.35s
== arm3 (8efc88252a4536d5e1553ad1152040e8be09931d): ./run-tests qubes/tests/ext_admin.py -q -p no:cacheprovider
TESTS exit=1
podman exit=0
1 failed, 4 passed, 1 warning in 0.43s
failed-or-error ids: 1
losetup: /tmp/tmp.nLT3tihvhh: failed to set up loop device: No such file or directory
FAILED qubes/tests/ext_admin.py::TC_50_Admin::test_002_backup_restore_tags_permission
1 failed, 4 passed, 1 warning in 0.43s
```

</details>

<details>
<summary>The CI commands of the repository, on this commit's tree and on main</summary>

Run by [ci-run.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/scripts/ci-run.sh) in a Fedora 41 container ([versions](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-head/versions.txt)) on the tree of this commit ([environment](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-head/env.txt)) and on `main` 54618967 ([environment](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-main/env.txt)). These are the commands of the CI jobs of the repository:

```
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
black -l80 --diff --check --extend-exclude artifacts/ qubes
```

Exit codes and last lines on the tree of this commit ([exit codes](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-head/exit-codes.txt), [last lines](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-head/summary-line.txt)):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1073 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 275.34s (0:04:35)
------------------------------------
Your code has been rated at 10.00/10

Success: no issues found in 63 source files
All done! ✨ 🍰 ✨
134 files would be left unchanged.
```

On `main` ([exit codes](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-main/exit-codes.txt), [last line](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-main/summary-line.txt)):

```
TESTS exit=1
PYLINT exit=0
MYPY exit=0
BLACK exit=0
podman exit=0
14 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 367.94s (0:06:07)
```

The 14 failed and 36 erroring tests are storage and pool tests that the container can't run. Their ids are the same on both trees, byte for byte ([this commit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-head/failed-ids.txt), [main](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b03a0aef4539a4e2f4cce14ad6d56c5815f2ff91/proofs/QubesOS__qubes-core-admin__1032-r2/checks/ci-main/failed-ids.txt)). The test record keeps these lines of each run, not the complete pytest output.

```
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_00_ReflinkOnBtrfs::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_01_ReflinkOnExt4::test_210_eq_files_by_attrs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_000_copy_file
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_001_copy_file_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_002_copy_file_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_003_copy_file_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_010_copy_file_mtime
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_011_copy_file_mtime_extend
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_012_copy_file_mtime_shrink
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_013_copy_file_mtime_shrink0
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_100_create_and_resize_files_and_update_loopdevs
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_200_eq_files_true
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_201_eq_files_false
ERROR qubes/tests/storage_reflink.py::TC_02_ReflinkOnXfs::test_210_eq_files_by_attrs
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_100_varlibqubes_btrfs_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_101_varlibqubes_btrfs_inaccessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_102_varlibqubes_ext4_accessible
FAILED qubes/tests/app.py::TC_80_QubesInitialPools::test_103_varlibqubes_ext4_inaccessible
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_001_snapshot_volume
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_005_appvm_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_006_template_volumes
FAILED qubes/tests/storage_file.py::TC_01_FileVolumes::test_007_resize_running
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_012_import_data_empty
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_100_remove_stale_precache_ok
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_101_remove_stale_precache_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_110_remove_stale_precache_stale
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_111_remove_stale_precache_stale_orphan
FAILED qubes/tests/storage_reflink.py::TC_10_ReflinkPool::test_120_private_snapshots_disabled
```

</details>

QubesOS/qubes-issues#11358

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
