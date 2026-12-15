`qfile-dom0-unpacker` stops a dom0 update transfer at 90% of the free space it sees when it starts. The UpdateVM can call `qubes.ReceiveUpdates` whenever it likes (the default policy allows it, and the service only checks that the caller is the UpdateVM), and nothing stops several calls at once. Each one gets its own 90%, so together they fill the disk, and they race on `/var/lib/qubes/updates/rpm` (`FileNotFoundError` tracebacks in `dom0updates_fatal()`).

This takes a non-blocking `flock` on `/var/lib/qubes/updates` before anything else and refuses a second transfer while one is running. That directory already exists (`0770 root:qubes`), so there is no lock file whose owner or mode could go wrong when the script is run as root. `qubes-dom0-update`'s own lock doesn't help here, because it only covers runs that dom0 starts.

Only a compromised UpdateVM can do this, and it can already withhold updates, so this is a low-priority robustness fix. The space comes back when the UpdateVM closes the connections, but it can keep them open.

Tested in a Qubes OS 4.3.2 dom0 (nested in KVM, `qubes-core-dom0-linux-4.3.26`), with this file installed over the package's `/usr/libexec/qubes/qubes-receive-updates`. `sys-firewall` (the UpdateVM) made 4 parallel unsolicited calls of 16 MiB each and kept them open 8 s. `/var/tmp` was a 64 MiB tmpfs for this, so one call may use at most 57.6 MiB:

| | Stock | This PR |
|---|---|---|
| `qfile-dom0-unpacker` processes | 4 | 1 |
| `/var/tmp` used | 64M of 64M, 0 available (100%) | 16M, 48M available (25%) |
| 4 KiB write to `/var/tmp` by dom0 | `No space left on device` | OK |
| Refused calls | none | 3: `Another update transfer is in progress` |
| Two normal `qubes-dom0-update --downloadonly` runs | | both exit 0, package received |

dom0's real root filesystem wasn't filled, because the lab is shared. On the default ext4 root the calls run as `user`, so they would use everything except ext4's 5% root reserve: other non-root dom0 processes would get `ENOSPC`, while root daemons keep the reserve. Btrfs and XFS have no such reserve. The commit applies unchanged on `release4.3`.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-core-admin-linux__receive-updates-lock/README.md

<details><summary>Before: stock qubes-receive-updates, 4 parallel calls</summary>

```
=== environment
hostname: dom0  boot_id: 67a87fa9-1d40-4abe-a6a0-7488be1aa60a  date: 2026-12-12T16:23:36Z
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
/dev/mapper/qubes_dom0-root   20G  8.8G  9.8G  48% /
/etc/qubes/policy.d/90-default-linux.policy:2:qubes.ReceiveUpdates    * @anyvm	dom0	allow
7f251b8b99a390a9e8e82aed98f3815215fb9549715c189c653668469a4517c5  /usr/libexec/qubes/qubes-receive-updates
total 280
-rw-r--r--. 1 user user 280666 Dec 12 16:23 qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
-rw-r--r--. 1 user user    558 Dec 12 16:23 sender.py

=== BEFORE: stock qubes-receive-updates (qubes-core-dom0-linux 4.3.26)
[before] unpackers running in dom0 (4 calls, 16 MiB each, held open 8 s):
  36802 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmp9mctczdi.UNTRUSTED --only-regular-files
  36806 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmpzxfg8biv.UNTRUSTED --only-regular-files
  36810 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmp0wyydxae.UNTRUSTED --only-regular-files
  36814 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmphmqdha9y.UNTRUSTED --only-regular-files
[before] df -h /var/tmp:
  Filesystem      Size  Used Avail Use% Mounted on
  tmpfs            64M   64M     0 100% /var/tmp
  dd: error writing '/var/tmp/dom0-write-probe': No space left on device
[before] 4 KiB write to /var/tmp by dom0: exit 1
[before] dom0 /var/log/qubes/qrexec.sys-firewall.log (new lines, notification noise removed):
  thread 'main' (37079) panicked at src/bin/notification-proxy-server.rs:24:6:
  note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
  EOF
  Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp9mctczdi.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  EOF
  Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpzxfg8biv.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
      subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
      ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
          str(os.getuid()), tmp_dir, '--only-regular-files'])
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
      raise CalledProcessError(retcode, cmd)
  subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpzxfg8biv.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  During handling of the above exception, another exception occurred:
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 151, in <module>
      main()
      ~~~~^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 147, in main
      handle_dom0updates(updatevm)
      ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 129, in handle_dom0updates
      dom0updates_fatal(str(e))
      ~~~~~~~~~~~~~~~~~^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 58, in dom0updates_fatal
      shutil.rmtree(updates_rpm_dir)
      ~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 763, in rmtree
      _rmtree_safe_fd(stack, onexc)
      ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 704, in _rmtree_safe_fd
      onexc(func, path, err)
      ~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 665, in _rmtree_safe_fd
      orig_st = os.lstat(name, dir_fd=dirfd)
  FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/updates/rpm'
  EOF
  Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp0wyydxae.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
      subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
      ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
          str(os.getuid()), tmp_dir, '--only-regular-files'])
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
      raise CalledProcessError(retcode, cmd)
  subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmp0wyydxae.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  During handling of the above exception, another exception occurred:
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 151, in <module>
      main()
      ~~~~^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 147, in main
      handle_dom0updates(updatevm)
      ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 129, in handle_dom0updates
      dom0updates_fatal(str(e))
      ~~~~~~~~~~~~~~~~~^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 58, in dom0updates_fatal
      shutil.rmtree(updates_rpm_dir)
      ~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 763, in rmtree
      _rmtree_safe_fd(stack, onexc)
      ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 704, in _rmtree_safe_fd
      onexc(func, path, err)
      ~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 665, in _rmtree_safe_fd
      orig_st = os.lstat(name, dir_fd=dirfd)
  FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/updates/rpm'
  EOF
  Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmphmqdha9y.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 85, in handle_dom0updates
      subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
      ~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
          str(os.getuid()), tmp_dir, '--only-regular-files'])
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/subprocess.py", line 419, in check_call
      raise CalledProcessError(retcode, cmd)
  subprocess.CalledProcessError: Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmphmqdha9y.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
  During handling of the above exception, another exception occurred:
  Traceback (most recent call last):
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 151, in <module>
      main()
      ~~~~^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 147, in main
      handle_dom0updates(updatevm)
      ~~~~~~~~~~~~~~~~~~^^^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 129, in handle_dom0updates
      dom0updates_fatal(str(e))
      ~~~~~~~~~~~~~~~~~^^^^^^^^
    File "/etc/qubes-rpc/qubes.ReceiveUpdates", line 58, in dom0updates_fatal
      shutil.rmtree(updates_rpm_dir)
      ~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 763, in rmtree
      _rmtree_safe_fd(stack, onexc)
      ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 704, in _rmtree_safe_fd
      onexc(func, path, err)
      ~~~~~^^^^^^^^^^^^^^^^^
    File "/usr/lib64/python3.13/shutil.py", line 665, in _rmtree_safe_fd
      orig_st = os.lstat(name, dir_fd=dirfd)
  FileNotFoundError: [Errno 2] No such file or directory: '/var/lib/qubes/updates/rpm'
```

</details>

<details><summary>After: patched qubes-receive-updates, 4 parallel calls, then normal updates</summary>

```
=== AFTER: patched qubes-receive-updates installed over the package's copy
--- /root/e2e/exp-u1-sub-lock/stock	2026-11-06 00:00:00.000000000 +0000
+++ /usr/libexec/qubes/qubes-receive-updates	2026-12-12 16:23:51.174458683 +0000
@@ -20,6 +20,7 @@
 #
 import os
 import os.path
+import fcntl
 import stat
 import re
 import sys
@@ -65,6 +66,15 @@
         print('Domain ' + str(source) + ' not allowed to send dom0 updates',
             file=sys.stderr)
         exit(1)
+    # One transfer at a time, until this process exits: parallel calls
+    # would each get their own free space limit in qfile-dom0-unpacker
+    # and race on updates_dir.
+    lock_fd = os.open(updates_dir, os.O_RDONLY)
+    try:
+        fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
+    except BlockingIOError:
+        print('Another update transfer is in progress', file=sys.stderr)
+        exit(1)
     # Clean old packages
     if os.path.exists(updates_rpm_dir):
         shutil.rmtree(updates_rpm_dir)
[after] unpackers running in dom0 (4 calls, 16 MiB each, held open 8 s):
  37132 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmpnqx6bm44.UNTRUSTED --only-regular-files
[after] df -h /var/tmp:
  Filesystem      Size  Used Avail Use% Mounted on
  tmpfs            64M   16M   48M  25% /var/tmp
[after] 4 KiB write to /var/tmp by dom0: exit 0
[after] dom0 /var/log/qubes/qrexec.sys-firewall.log (new lines, notification noise removed):
  Another update transfer is in progress
  Another update transfer is in progress
  Another update transfer is in progress
  thread 'main' (37183) panicked at src/bin/notification-proxy-server.rs:24:6:
  note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
  EOF
  Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpnqx6bm44.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.

=== REGRESSION: two normal qubes-dom0-update --downloadonly runs in a row, patched
Updating and loading repositories:
 Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
Repositories loaded.
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
Updating and loading repositories:
 Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
Repositories loaded.
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
--- a call started while a normal update transfer holds the lock is refused
[sender b.rpm] receiver closed connection early
Exception ignored while flushing sys.stdout:
BrokenPipeError: [Errno 32] Broken pipe
second call exit: 1
note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace
EOF
Command '['/usr/libexec/qubes/qfile-dom0-unpacker', '1000', '/var/tmp/qubes-updates-tmpcz99ba9i.UNTRUSTED', '--only-regular-files']' returned non-zero exit status 121.
=== restore stock
rpm -V qubes-core-dom0-linux: clean
```

</details>

Written with AI assistance.
