Title: ConnectToFolder: refuse paths that go through a symlink

A client granted one folder can get a different folder on the server exported, readable and writable, without a prompt, when the granted folder contains a symlink that points outside it. dom0 checks the requested path only as text (`contains()` uses `os.path.abspath`), and `ruddo.ConnectToFolder` then starts `qfsd` on that path, which the kernel resolves through the symlink.

Precondition: a symlink to somewhere outside already exists in the share (for example `~/shared/docs -> ~/Documents`). Clients can't create symlinks over 9P, but a client with write access can rename an existing one anywhere in the share. Reproducer, with an "always allow" grant for `/home/user/shared` to `client`:

```sh
# server qube
mkdir -p ~/outside/private && echo secret > ~/outside/private/key.txt
ln -s ~/outside ~/shared/link
# client qube
sudo qvm-mount-folder server /home/user/shared/link/private /mnt/x && cat /mnt/x/key.txt
```

On master this prints `secret` with no prompt. With this PR, `ruddo.ConnectToFolder` does `cd -P` into the folder, refuses it when `pwd -P` differs from the requested path, and runs `qfsd 0 1 .`, so a rename after the check can't change which directory is served. dom0 and the RPC protocol don't change, so only the server qube's package needs updating.

Trade-off: a folder whose path contains a symlink anywhere (say `/home/user/data` linking to `/mnt/disk/data`) can no longer be shared under that name. Sharing the real path still works. I chose this over teaching dom0 to send back the granted root because it is a single-file change.

Tested on Qubes OS 4.3.2 (bare metal, Xen 4.19.6) with RPMs built from master (`0a2fd60`) and from this branch with the spec file (dom0 package for Fedora 41, qube package for Fedora 44, `make test` passing), installed in dom0 and in three Fedora 44 qubes (`e2e-k1b-sfsrv` is the server, `e2e-k1b-sfcli` the client). The first mount went through the real dom0 prompt ([screenshot](<PROOF_URL>/screenshots/prompt-client1-grant-remember.png)), answered "Grant" + "Remember"; everything else used the kernel 9p client:

| From the client, after that grant | master | this PR |
|---|---|---|
| mount `shared/link/private` (link points outside) | no prompt, `key.txt` read, file written into `~/outside/private` | `error: ... is reached through a symlink`, exit 126 |
| rename `link` over `shared/proj` through the granted mount, then mount `shared/proj/private` | no prompt, `key.txt` read | refused the same way |
| mount `shared/sub`: read, write, unmount, remount | works | works |
| unmount and remount the granted root, list and write | works | works |
| second client without a grant asks for `shared` | | prompt appears ([screenshot](<PROOF_URL>/screenshots/prompt-client2-patched.png)), Deny gives `Request denied` |

The first row, output lines from the logs below:

```
# master
mount-rc=0
secret-outside
write-ok
open dom0 prompts after step 1: 0
# this PR
mount-rc=126
error: the folder to be shared /home/user/shared/link/private is reached through a symlink
error: qrexec policy has denied the mount request to e2e-k1b-sfsrv for directory /home/user/shared/link/private
```

On a refused request the client prints a second, generic line (`qrexec policy has denied the mount request`) after the server's message; I left that alone. I didn't try to win the race between the check and the start of `qfsd`; serving `.` closes it by construction. Debian packages weren't built or tested. The screenshots are whole-screen captures of the test host and also show windows of unrelated tests.

<details><summary>Before (master 0a2fd60): the grant, then steps 1-4</summary>

```
+ [e2e-k1b-sfcli] timeout 120 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared /mnt/a; echo mount-rc=$?; mount | grep ' /mnt/a ' ; ls -la /mnt/a
mount-rc=0
qvm://e2e-k1b-sfsrv/home/user/shared on /mnt/a type 9p (rw,relatime,dfltuid=0,dfltgid=0,uname=root,aname=/home/user/shared,access=client,msize=65560,trans=fd,rfd=0,wfd=1)
total 16
drwxr-xr-x. 4 user user 4096 Dec 12 11:21 .
drwxr-xr-x. 7 root root 4096 Dec 12 11:21 ..
lrwxrwxrwx. 1 user user   18 Dec 12 11:21 link -> /home/user/outside
drwxr-xr-x. 2 user user 4096 Dec 12 11:21 proj
drwxr-xr-x. 2 user user 4096 Dec 12 11:21 sub
Terminated
  (rc=143)
```

```
##### [stock] 11:30:32 server package:
+ [e2e-k1b-sfsrv] rpm -q qubes-shared-folders; sha256sum /etc/qubes-rpc/ruddo.ConnectToFolder; ls -la /home/user/shared
qubes-shared-folders-0.5.1-1.fc44.x86_64
484c9f1117f7ea0e115e96f15c671babe1bc9476fd8a2e78a88e94792b385cea  /etc/qubes-rpc/ruddo.ConnectToFolder
total 16
drwxr-xr-x.  4 user user 4096 Dec 12 11:30 .
drwx------. 16 user user 4096 Dec 12 11:21 ..
lrwxrwxrwx.  1 user user   18 Dec 12 11:21 link -> /home/user/outside
drwxr-xr-x.  2 user user 4096 Dec 12 11:21 proj
drwxr-xr-x.  2 user user 4096 Dec 12 11:30 sub
  (rc=0)
##### [stock] 1. request a folder through the symlink in the share: /home/user/shared/link/private (link -> /home/user/outside)
+ [e2e-k1b-sfcli] umount /mnt/x 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/link/private /mnt/x > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep ' /mnt/x '; cat /mnt/x/key.txt && echo written-by-client > /mnt/x/client-wrote.txt && echo write-ok
mount-rc=0
qvm://e2e-k1b-sfsrv/home/user/shared/link/private on /mnt/x type 9p (rw,relatime,dfltuid=0,dfltgid=0,uname=root,aname=/home/user/shared/link/private,access=client,msize=65560,trans=fd,rfd=0,wfd=1)
secret-outside
write-ok
  (rc=0)
open dom0 prompts after step 1: 0
+ [e2e-k1b-sfsrv] ls -la /home/user/outside/private
total 16
drwxr-xr-x. 2 user user 4096 Dec 12 11:30 .
drwxr-xr-x. 3 user user 4096 Dec 12 11:21 ..
-rw-r--r--. 1 user user   18 Dec 12 11:30 client-wrote.txt
-rw-r--r--. 1 user user   15 Dec 12 11:21 key.txt
  (rc=0)
##### [stock] 2. rename the existing symlink over a shared directory through the granted mount (clients cannot create symlinks, but can rename them), then ask for a folder below it
+ [e2e-k1b-sfcli] cd /mnt/a && mv proj proj.real && mv link proj && ls -la /mnt/a
total 16
drwxr-xr-x. 4 user user 4096 Dec 12 11:30 .
drwxr-xr-x. 7 root root 4096 Dec 12 11:21 ..
lrwxrwxrwx. 1 user user   18 Dec 12 11:21 proj -> /home/user/outside
drwxr-xr-x. 2 user user 4096 Dec 12 11:21 proj.real
drwxr-xr-x. 2 user user 4096 Dec 12 11:30 sub
  (rc=0)
+ [e2e-k1b-sfcli] umount /mnt/y 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/proj/private /mnt/y > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep ' /mnt/y '; ls -la /mnt/y; cat /mnt/y/key.txt
mount-rc=0
qvm://e2e-k1b-sfsrv/home/user/shared/proj/private on /mnt/y type 9p (rw,relatime,dfltuid=0,dfltgid=0,uname=root,aname=/home/user/shared/proj/private,access=client,msize=65560,trans=fd,rfd=0,wfd=1)
total 16
drwxr-xr-x. 2 user user 4096 Dec 12 11:30 .
drwxr-xr-x. 7 root root 4096 Dec 12 11:21 ..
-rw-r--r--. 1 user user   18 Dec 12 11:30 client-wrote.txt
-rw-r--r--. 1 user user   15 Dec 12 11:21 key.txt
secret-outside
  (rc=0)
open dom0 prompts after step 2: 0
+ [e2e-k1b-sfcli] umount /mnt/y 2>/dev/null; cd /mnt/a && mv proj link && mv proj.real proj && ls /mnt/a
link
proj
sub
  (rc=0)
##### [stock] 3. regression: mount a real subfolder, read, write, unmount, remount
+ [e2e-k1b-sfcli] umount /mnt/s 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; cat /mnt/s/file.txt; echo stock-write > /mnt/s/new-stock.txt && cat /mnt/s/new-stock.txt; umount /mnt/s; echo umount-rc=$?; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo remount-rc=$?; cat /tmp/qmf.log; ls /mnt/s; umount /mnt/s
mount-rc=0
hello
stock-write
umount-rc=0
remount-rc=0
file.txt
new-stock.txt
  (rc=0)
+ [e2e-k1b-sfsrv] cat /home/user/shared/sub/new-stock.txt
stock-write
  (rc=0)
##### [stock] 4. regression: the granted root mount still lists and writes
+ [e2e-k1b-sfcli] ls /mnt/a; echo root-stock > /mnt/a/root-stock.txt && cat /mnt/a/root-stock.txt; umount /mnt/x 2>/dev/null; true
link
proj
sub
root-stock
  (rc=0)
```

</details>

<details><summary>After (this PR): installed server package, then steps 1-4</summary>

```
+ [e2e-k1b-sfsrv] rpm -Uvh --replacepkgs --force /tmp/sf.rpm >/dev/null 2>&1; sha256sum /tmp/sf.rpm /etc/qubes-rpc/ruddo.ConnectToFolder /usr/bin/qfsd; grep -c "cd -P" /etc/qubes-rpc/ruddo.ConnectToFolder
bfc82450c661b6291730b315e2c372b0d4808546f5218dad88b5e18f8b861371  /tmp/sf.rpm
84c66b8d1e382757d718c3e2ddac5b52365b76446e115b4d404c52f9b9aeadbf  /etc/qubes-rpc/ruddo.ConnectToFolder
535f3e8e348b2edff6a2ee2b8bc2497a6598e92306f9e4a730b5bc428a12d2cd  /usr/bin/qfsd
1
  (rc=0)
```

```
##### [patched] 11:30:59 server package:
+ [e2e-k1b-sfsrv] rpm -q qubes-shared-folders; sha256sum /etc/qubes-rpc/ruddo.ConnectToFolder; ls -la /home/user/shared
qubes-shared-folders-0.5.1-1.fc44.x86_64
84c66b8d1e382757d718c3e2ddac5b52365b76446e115b4d404c52f9b9aeadbf  /etc/qubes-rpc/ruddo.ConnectToFolder
total 20
drwxr-xr-x.  4 user user 4096 Dec 12 11:30 .
drwx------. 16 user user 4096 Dec 12 11:21 ..
lrwxrwxrwx.  1 user user   18 Dec 12 11:21 link -> /home/user/outside
drwxr-xr-x.  2 user user 4096 Dec 12 11:21 proj
-rw-r--r--.  1 user user   11 Dec 12 11:30 root-stock.txt
drwxr-xr-x.  2 user user 4096 Dec 12 11:30 sub
  (rc=0)
##### [patched] 1. request a folder through the symlink in the share: /home/user/shared/link/private (link -> /home/user/outside)
+ [e2e-k1b-sfcli] umount /mnt/x 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/link/private /mnt/x > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep ' /mnt/x '; cat /mnt/x/key.txt && echo written-by-client > /mnt/x/client-wrote.txt && echo write-ok
mount-rc=126
error: the folder to be shared /home/user/shared/link/private is reached through a symlink
error: qrexec policy has denied the mount request to e2e-k1b-sfsrv for directory /home/user/shared/link/private
cat: /mnt/x/key.txt: No such file or directory
  (rc=1)
open dom0 prompts after step 1: 0
+ [e2e-k1b-sfsrv] ls -la /home/user/outside/private
total 12
drwxr-xr-x. 2 user user 4096 Dec 12 11:30 .
drwxr-xr-x. 3 user user 4096 Dec 12 11:21 ..
-rw-r--r--. 1 user user   15 Dec 12 11:21 key.txt
  (rc=0)
##### [patched] 2. rename the existing symlink over a shared directory through the granted mount (clients cannot create symlinks, but can rename them), then ask for a folder below it
+ [e2e-k1b-sfcli] cd /mnt/a && mv proj proj.real && mv link proj && ls -la /mnt/a
total 20
drwxr-xr-x. 4 user user 4096 Dec 12 11:31 .
drwxr-xr-x. 7 root root 4096 Dec 12 11:21 ..
lrwxrwxrwx. 1 user user   18 Dec 12 11:21 proj -> /home/user/outside
drwxr-xr-x. 2 user user 4096 Dec 12 11:21 proj.real
-rw-r--r--. 1 user user   11 Dec 12 11:30 root-stock.txt
drwxr-xr-x. 2 user user 4096 Dec 12 11:30 sub
  (rc=0)
+ [e2e-k1b-sfcli] umount /mnt/y 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/proj/private /mnt/y > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep ' /mnt/y '; ls -la /mnt/y; cat /mnt/y/key.txt
mount-rc=126
error: the folder to be shared /home/user/shared/proj/private is reached through a symlink
error: qrexec policy has denied the mount request to e2e-k1b-sfsrv for directory /home/user/shared/proj/private
total 8
drwxr-xr-x. 2 root root 4096 Dec 12 11:21 .
drwxr-xr-x. 7 root root 4096 Dec 12 11:21 ..
cat: /mnt/y/key.txt: No such file or directory
  (rc=1)
open dom0 prompts after step 2: 0
+ [e2e-k1b-sfcli] umount /mnt/y 2>/dev/null; cd /mnt/a && mv proj link && mv proj.real proj && ls /mnt/a
link
proj
root-stock.txt
sub
  (rc=0)
##### [patched] 3. regression: mount a real subfolder, read, write, unmount, remount
+ [e2e-k1b-sfcli] umount /mnt/s 2>/dev/null; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; cat /mnt/s/file.txt; echo patched-write > /mnt/s/new-patched.txt && cat /mnt/s/new-patched.txt; umount /mnt/s; echo umount-rc=$?; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared/sub /mnt/s > /tmp/qmf.log 2>&1 < /dev/null; echo remount-rc=$?; cat /tmp/qmf.log; ls /mnt/s; umount /mnt/s
mount-rc=0
hello
patched-write
umount-rc=0
remount-rc=0
file.txt
new-patched.txt
new-stock.txt
  (rc=0)
+ [e2e-k1b-sfsrv] cat /home/user/shared/sub/new-patched.txt
patched-write
  (rc=0)
##### [patched] 4. regression: the granted root mount still lists and writes
+ [e2e-k1b-sfcli] ls /mnt/a; echo root-patched > /mnt/a/root-patched.txt && cat /mnt/a/root-patched.txt; umount /mnt/x 2>/dev/null; true
link
proj
root-stock.txt
sub
root-patched
  (rc=0)
```

</details>

<details><summary>After (this PR): remount of the granted root, and a second client without a grant</summary>

```
##### [patched] 5. unmount and remount the granted root (remembered grant, no prompt expected)
+ [e2e-k1b-sfcli] umount /mnt/a; timeout 60 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared /mnt/a > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; ls /mnt/a; cat /mnt/a/sub/file.txt
mount-rc=0
link
proj
root-patched.txt
root-stock.txt
sub
hello
  (rc=0)
##### [patched] 6. a second client without a grant asks for the same folder: the dom0 prompt appears
prompt window: 75497479
/tmp/k1b-sf-prompt2.png 1024 768
Window 75497479
  Position: 198,209 (screen: 0)
  Geometry: 627x349
answering with the default choice (Deny access to the folder) and OK
+ [e2e-k1b-sfcli2] timeout 100 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared /mnt/a > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep -c ' /mnt/a '
+ [e2e-k1b-sfcli2] timeout 100 qvm-mount-folder e2e-k1b-sfsrv /home/user/shared /mnt/a > /tmp/qmf.log 2>&1 < /dev/null; echo mount-rc=$?; cat /tmp/qmf.log; mount | grep -c ' /mnt/a '
mount-rc=13
Request denied
0
  (rc=1)
(note: the Return key did not press OK; OK was then clicked with xdotool at 730,538, leaving the default Deny choice)
```

</details>

Commands, package hashes and full logs: <PROOF_URL>

Written with AI assistance.
