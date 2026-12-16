On Whonix-Workstation, `replace-ips` runs as root at every boot. It rewrites IP addresses in two files in the user's home, `~/.xchat2/xchat.conf` and `~/.config/hexchat/hexchat.conf`. If `user` replaces one of them with a symlink to a root-owned file, root rewrites that file when it contains one of the addresses being replaced. If one of them is a FIFO, `replace-ips` blocks and `qubes-whonix-postinit.service` stays in `activating`. This matters mostly with user-sysmaint-split, where `user` is not root.

This PR passes an opener to the two `open()` calls in `replace_ip()`. For paths under `/home/`, it opens the file without following a final symlink and without blocking. It then accepts only a regular file owned by the owner of that home directory, and truncates only after that check. If the check fails, the existing "failed to open" error path skips the file. Other files, such as `/etc/resolv.conf`, open as before.

One behaviour change: a config file that is itself a symlink is now skipped, with the existing error message. A symlinked parent directory still works when it leads to the user's own file.

Fixes #10

<details><summary><strong>Testing and verification</strong></summary>

I built the .deb in Debian trixie three times: from master, from this branch, and from this branch with the fix reverted. On Qubes OS 4.3.2, I booted a Whonix-Workstation 18 AppVM with `~/.xchat2/xchat.conf` as a symlink to a root-owned file and `~/.config/hexchat/hexchat.conf` as a FIFO. On master and with the revert, the root file was rewritten and boot didn't finish within 240 s. On this branch, both files were skipped, the root file stayed unchanged and the service reached `active`/`exited`. With a regular `~/.xchat2/xchat.conf`, the addresses were updated as before, and so was `/etc/resolv.conf`. I didn't test IPv6 rewrites, because the lab qube has only IPv4 addresses. Logs, container edge cases, and pylint and bandit results are on the proof page: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

master:
```
ActiveState=activating
SubState=start
default_ws = 10.137.0.27
```

this branch:
```
ActiveState=active
SubState=exited
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
default_ws = 10.152.152.11
```

</details>
