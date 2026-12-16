On Whonix-Workstation, `replace-ips` runs as root at every boot. It rewrites IP addresses in `~/.xchat2/xchat.conf` and `~/.config/hexchat/hexchat.conf`. If `user` replaces one of them with a symlink to a root-owned file, root rewrites that file when it contains one of the addresses being replaced. A FIFO at either path blocks `replace-ips`. The service stays in `activating`. This matters mostly with user-sysmaint-split, where `user` is not root.

Under `/home/`, `replace-ips` now opens files without following a final symlink or blocking. Before truncating, it checks that the file is regular and has the same owner as the home directory. If the check fails, the existing "failed to open" error path skips the file. 

A config file that is itself a symlink is now skipped with the existing error message. A symlinked parent directory still works when it leads to the user's own file.

<details><summary><strong>Testing and verification</strong></summary>

I built the .deb in Debian trixie from master, this branch and this branch with the fix reverted. On Qubes OS 4.3.2, I booted a Whonix-Workstation 18 AppVM with `~/.xchat2/xchat.conf` as a symlink to a root-owned file and `~/.config/hexchat/hexchat.conf` as a FIFO. On master and with the revert, the root file was rewritten and boot didn't finish within 240 s. On this branch, both files were skipped, the root file stayed unchanged and the service reached `active`/`exited`. Addresses in a regular `~/.xchat2/xchat.conf` and `/etc/resolv.conf` were updated as before. I didn't test IPv6 rewrites, because the lab qube has only IPv4 addresses. Logs, container edge cases, and pylint and bandit results are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/Whonix__qubes-whonix__11-v3/README.md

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

Fixes #10

Written with AI assistance: an AI model found the bug, rewrote the patch and this text, and ran the container and live Qubes OS tests; nothing was checked by hand.
