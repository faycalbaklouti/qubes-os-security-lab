The unprivileged user on Whonix-Workstation can make root rewrite IP addresses in a root-owned file at boot, when that file contains one of the addresses being replaced. A FIFO in place of the same config files makes the boot service hang, and boot doesn't finish.

This happens because `replace-ips` opens `~/.xchat2/xchat.conf` and `~/.config/hexchat/hexchat.conf` as root with plain `open()`. A symlink there is followed to any file, and a FIFO blocks the open.

With this change, files under `/home/` are opened without following a final symlink and without blocking. A file is accepted only if it is a regular file owned by the owner of the home directory, and it is truncated only after that check. Any other file is skipped with the existing "failed to open" error. Other paths, such as `/etc/resolv.conf`, open as before.

There is one change in behaviour. A config file that is itself a symlink is now skipped. A symlinked parent directory still works when the file belongs to the home directory's owner.

<details><summary><strong>Testing and verification</strong></summary>

I built the 1:25.9-1 .deb from master, from this branch, and from this branch with the fix reverted. I installed each one in a Whonix-Workstation 18 template on Qubes OS 4.3.2 and booted an app qube. With a symlink to a root-owned file at `~/.xchat2/xchat.conf` and a FIFO at `~/.config/hexchat/hexchat.conf`, master and the revert rewrote the root file, and boot didn't finish within 240 s. With this branch, both files were skipped with the error message, the root file stayed unchanged, and the service finished. In normal use, a regular `~/.xchat2/xchat.conf` and `/etc/resolv.conf` still got the new addresses. I didn't test IPv6 rewrites, because the lab qube has only IPv4 addresses. Logs, container edge cases, and pylint and bandit results are on the proof page: PROOF_URL

</details>

<details><summary>master</summary>

Setup, as user: `ln -s /rw/victim.conf ~/.xchat2/xchat.conf && mkfifo ~/.config/hexchat/hexchat.conf` (`/rw/victim.conf` is root-owned 0600 with `default_ws = 10.152.152.11`)

```
$ timeout 240 systemctl is-system-running --wait; echo "wait rc=$?"
wait rc=124
$ systemctl show -p ActiveState,SubState qubes-whonix-postinit
ActiveState=activating
SubState=start
$ cat /rw/victim.conf
root-secret-header
default_ws = 10.137.0.27
```

</details>

<details><summary>this branch</summary>

Same setup as on master.

```
$ systemctl show -p ActiveState,SubState qubes-whonix-postinit
ActiveState=active
SubState=exited
$ journalctl -b -u qubes-whonix-postinit -o cat | grep ERROR
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
$ cat /rw/victim.conf
root-secret-header
default_ws = 10.152.152.11
```

</details>

<details><summary>this branch with the fix reverted</summary>

Same setup as on master. The query for the service state timed out in qrexec, so it isn't shown.

```
$ timeout 240 systemctl is-system-running --wait; echo "wait rc=$?"
wait rc=124
$ cat /rw/victim.conf
root-secret-header
default_ws = 10.137.0.27
```

</details>

<details><summary>normal use on this branch</summary>

A regular `~/.xchat2/xchat.conf` that started with `network_server = 10.152.152.10` and `dcc_ip = 10.152.152.11`:

```
$ ls -l /home/user/.xchat2/xchat.conf; cat /home/user/.xchat2/xchat.conf; grep ^nameserver /etc/resolv.conf
-rw-rw---- 1 user user 51 Dec 16  2026 /home/user/.xchat2/xchat.conf
network_server = 10.138.18.33
dcc_ip = 10.137.0.27
nameserver 10.138.18.33
```

</details>

<details><summary>edge cases in a Debian trixie container</summary>

This runs the real script as root against symlinks, a FIFO, a symlinked directory, a hard link, another account's file and a non-UTF-8 root file (`scripts/edge-cases.sh`).

```
## harness base
SUMMARY: 3 passed, 6 failed
## harness head
SUMMARY: 11 passed, 0 failed
## harness revert
SUMMARY: 3 passed, 6 failed
```

</details>

Fixes #10

Written with AI assistance: an AI model found the bug, wrote the patch and this text, and ran the container and live Qubes OS tests, without manual verification.
