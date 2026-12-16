# FACTS: Whonix/qubes-whonix#11 (rewritten patch, current tree)

Title (unchanged): replace-ips: open /home config paths with O_NOFOLLOW [bug:low]
Kind: bug:low (same as issue #10; cross-family kind check of 14 Dec kept bug:low: only the tracked Whonix IP gets replaced in a root file that already contains it; a FIFO hang is DoS). Not a sec item, so no security-grounds paragraph.

## Symptom, who, when
- On Whonix-Workstation, `replace-ips` runs as root from `qubes-whonix-postinit.service` at every boot. It updates IP addresses in fixed config files, including two in the user's home: `~/.xchat2/xchat.conf` (XChat) and `~/.config/hexchat/hexchat.conf` (HexChat).
- It opens those two files with plain `open()`. The unprivileged `user` can replace either one with a symlink to a root-owned file. Root then rewrites that file if it contains one of the IP addresses being replaced (in the live run: `default_ws = 10.152.152.11` became the qube's new IP in a root-owned 0600 file).
- A FIFO in place of either file makes `replace-ips` block at boot, and `qubes-whonix-postinit.service` stays in `activating`.
- Who: any Whonix-Workstation qube; matters mostly with user-sysmaint-split, where `user` is not root.

## Cause
`replace_ip()` opens every file in its list the same way; the files under `/home/user` are controlled by the user, the others are not.

## The change
- One opener function, passed as `opener=` to the two existing `open()` calls in `replace_ip()` (read and write). Nothing else in the script changes.
- For paths under `/home/`: open with `O_NOFOLLOW | O_NONBLOCK`, without `O_CREAT`/`O_TRUNC`; `fstat` the descriptor; accept only a regular file with the same owner as the home directory; truncate only after that check. On refusal, the descriptor is closed and the existing "failed to open" error path skips the file.
- Other paths (`/etc/resolv.conf` and the rest) open exactly as before.
- Behaviour change: a config file that is itself a symlink is now skipped with the existing error message. A symlinked parent directory still works when it leads to the user's own file.

## Why this design (only if asked)
- The check runs on the opened descriptor, so the user can't swap the file between a check and the open.
- Checking the owner (not just "not root") also refuses a hard link to a root file and files of other accounts such as `sysmaint`, so no per-component path walk is needed.
- Diff: 1 file, 40 insertions, 2 deletions (the previous head was 46/4).

## Verification (all goes into the Testing fold and plain folds; numbers are on the proof page)
- Built `qubes-whonix` 1:25.9-1 .deb packages with `dpkg-buildpackage` in Debian trixie from master f4176a73, from this branch, and from this branch with the fix reverted. The revert .deb is byte-identical to the master one (sha256 c7c9427a...).
- pylint 10.00/10 on master and on the branch; bandit: the same 25 Low findings on both, none new.
- Edge cases, real script run as root in a Debian trixie container (`edge-cases.log`): master and revert fail 6 of 9 checks (symlink to root file followed, FIFO hangs with timeout rc=124, symlinked directory to a root file, hard link to a root file, another account's file via a symlinked directory, non-UTF-8 root file changed); the branch passes 11 of 11 (also: no descriptor left open after refusals, a refused write leaves the file intact, missing files are not created).
- Live, Qubes OS 4.3.2, Whonix-Workstation 18 template clone with the .deb installed, AppVM booted so the service runs (setup: `~/.xchat2/xchat.conf` symlink to root-owned 0600 `/rw/victim.conf`, `~/.config/hexchat/hexchat.conf` a FIFO):
  - master: the root file was rewritten (`default_ws = 10.137.0.27`, sha256 724e74a8 -> e9e1fbab); `qubes-whonix-postinit` stayed `activating`/`start` with `replace-ips` still running 6 min after boot; `systemctl is-system-running --wait` timed out after 240 s.
  - this branch: both home paths logged `ERROR: IPv4: file existing but failed to open for reading`; root file unchanged (724e74a8, `default_ws = 10.152.152.11`); service `active`/`exited`, no `replace-ips` process; `/etc/resolv.conf` updated.
  - reverted: root file rewritten as on master (e9e1fbab); boot didn't finish within 240 s (`is-system-running --wait` timed out); the service-state query then timed out in qrexec, so no state is claimed.
  - normal use on this branch (regular `~/.xchat2/xchat.conf`, `/etc/resolv.conf`): a regular `~/.xchat2/xchat.conf` went from `network_server = 10.152.152.10` / `dcc_ip = 10.152.152.11` to `network_server = 10.138.18.33` / `dcc_ip = 10.137.0.27`, still owned by `user`; `/etc/resolv.conf` has `nameserver 10.138.18.33`; service `active`/`exited`.
- Not tested: IPv6 rewrites (the lab qube has only IPv4 addresses in QubesDB). CodeQL runs only in GitHub Actions.
- KSM: on at the outer KVM host of the nested lab; functional checks only.
- Proof page: PROOF_URL (README.md of the proof folder; logs/ next to it)

## Decisive lines for the folds (verbatim, from the proof logs)
master boot (logs/boot-master.log):
```
ActiveState=activating
SubState=start
   1000       06:33 /usr/bin/python3 -Bsu /usr/lib/qubes-whonix/replace-ips
INFO: Whonix-Workstation, replacing IPv4 address(es) shown to Gateway: 'IPv4': filename from filelist updated : '/home/user/.xchat2/xchat.conf' '10.137.0.27'
[test-ws:root]$ sha256sum /rw/victim.conf; cat /rw/victim.conf
e9e1fbabc66b230386037d3d4ca9b5ba36786af786fe7a538e178546637ab30e  /rw/victim.conf
root-secret-header
default_ws = 10.137.0.27
```
PR branch boot (logs/boot-pr.log):
```
ActiveState=active
SubState=exited
no replace-ips process
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
[test-ws:root]$ sha256sum /rw/victim.conf; cat /rw/victim.conf
724e74a814120841bf4867c5dfa288b942ef1c570372410c2cc15c9c775d6051  /rw/victim.conf
root-secret-header
default_ws = 10.152.152.11
```
normal use on the PR branch (logs/boot-pr-normal-use.log):
```
-rw-rw---- 1 user user 51 Dec 16  2026 /home/user/.xchat2/xchat.conf
network_server = 10.138.18.33
dcc_ip = 10.137.0.27
nameserver 10.138.18.33
```
edge cases (logs/edge-cases.log): `SUMMARY: 3 passed, 6 failed` on master and on the revert, `SUMMARY: 11 passed, 0 failed` on the PR branch.

## Disclosure (added by the lane after the body, not by the writer)
Written with AI assistance: an AI model found the bug, rewrote the patch and this text, and ran the container and live Qubes OS tests; nothing was checked by hand.

## References
- Fixes #10
