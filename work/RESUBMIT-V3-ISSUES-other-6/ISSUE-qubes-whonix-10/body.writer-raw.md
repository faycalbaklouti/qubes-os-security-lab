replace-ips follows symlinks and blocks on FIFOs under /home/user

At boot, `qubes-whonix-postinit.service` runs `/usr/lib/qubes-whonix/replace-ips` as root to put the qube's new IP into a list of config files, including `/home/user/.xchat2/xchat.conf` and `/home/user/.config/hexchat/hexchat.conf`. The script opens each path with plain `open()` (https://github.com/Whonix/qubes-whonix/blob/f4176a737239723554c20089e2cd3ddba7174264/usr/lib/qubes-whonix/replace-ips#L229-L256). If `user` has made one of these paths a symlink, root follows it and replaces the IP in the target, even a root-owned `0600` file. If one of them is a FIFO, `replace-ips` blocks on it and the service stays in `activating (start)`.

I saw this on a `whonix-workstation-18` clone (Debian 13.5) on Qubes OS 4.3.2 with `qubes-whonix` `1:25.9-1` built from `f4176a73`. I did not check earlier versions.

Steps to reproduce:

1. In the Whonix-Workstation qube: `sudo sh -c 'printf "root-header\ndefault_ws = 10.152.152.11\n" > /rw/root-test.conf && chmod 600 /rw/root-test.conf'`
2. As `user` in the same qube: `mkdir -p ~/.xchat2 ~/.config/hexchat; ln -sf /rw/root-test.conf ~/.xchat2/xchat.conf; mkfifo ~/.config/hexchat/hexchat.conf`
3. In dom0: `qvm-shutdown --wait <ws>; qvm-prefs <ws> ip 10.137.0.231; qvm-start <ws>`
4. In the qube: `systemctl status qubes-whonix-postinit; sudo cat /rw/root-test.conf`

Expected: `replace-ips` leaves the symlink and the FIFO alone, `/rw/root-test.conf` still reads `default_ws = 10.152.152.11`, and the service finishes.

Actual: `/rw/root-test.conf` reads `default_ws = 10.137.0.231`, and the service sits in `activating (start)` with `replace-ips` still running.

<details><summary>Decisive lines from the base run</summary>

```
ActiveState=activating
SubState=start
    981       00:19 /usr/bin/python3 -Bsu /usr/lib/qubes-whonix/replace-ips
INFO: Whonix-Workstation, replacing IPv4 address(es) shown to Gateway: 'IPv4': filename from filelist updated : '/home/user/.xchat2/xchat.conf' '10.137.0.231'
default_ws = 10.137.0.231
```

</details>

In the live run the script only changed the IPv4 address in a root-owned file that already held the Whonix address. In a container test of the same script, outside a Whonix qube, it also truncated a non-UTF-8 file reached through such a symlink to 0 bytes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Whonix__qubes-whonix__issue-10/qubes-whonix-edges-prefix.txt

Normal use needs no workaround; just make sure those two paths are regular files or absent.

I have proposed a fix in #11. It opens `/home` paths with `O_NOFOLLOW` and refuses non-regular or root-owned files. The trade-off is that a config path under `/home/user` that goes through a symlink is skipped with an error instead of rewritten. The live before/after on Qubes OS 4.3.2 and a regression check are on the proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
