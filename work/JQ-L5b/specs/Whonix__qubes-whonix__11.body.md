At boot, `qubes-whonix-postinit.service` runs `/usr/lib/qubes-whonix/replace-ips` as root to update IP addresses in config files under `/etc` and `/home/user` (`~/.xchat2/xchat.conf`, `~/.config/hexchat/hexchat.conf`, `~/.torchat/torchat.ini`). It opens the `/home/user` paths with plain `open()`, so the unprivileged `user` can point one of them at a root-owned file with a symlink and have root rewrite IP addresses in that file, or put a FIFO there and hang the service at boot.

This walks `/home/...` paths one component at a time with `O_DIRECTORY | O_NOFOLLOW` and opens the file with `O_NOFOLLOW | O_NONBLOCK`, refusing anything that isn't a regular file or is owned by root. Trade-off: a config path under `/home/user` that goes through a symlink (the file or a parent directory) is now skipped with an error log instead of rewritten.

Fixes #10

Key lines from the live runs (full traces below):

```text
# setup: ~/.xchat2/xchat.conf -> root-owned 0600 /rw/l5-victim.conf (default_ws = 10.152.152.11),
#        ~/.config/hexchat/hexchat.conf is a FIFO; the qube's IP is changed and it boots
# base f4176a73: service still starting, replace-ips blocked on the FIFO, root file rewritten
ActiveState=activating
SubState=start
    981       00:19 /usr/bin/python3 -Bsu /usr/lib/qubes-whonix/replace-ips
default_ws = 10.137.0.231
# head b392e8c9: both paths refused, service finished, root file unchanged
ActiveState=active
SubState=exited
no hung replace-ips process
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
default_ws = 10.152.152.11
```

Tested on Qubes OS 4.3.2 in a nested KVM lab (KSM on at the outer host; functional checks only). `qubes-whonix` `1:25.9-1` `.deb` packages built from base `f4176a73` and this PR's head `b392e8c9` were installed in a `whonix-workstation-18` clone (Debian 13.5); each run set the AppVM's IP to `10.137.0.231` and booted it. On the head build, after another IP change, a regular user-owned `~/.xchat2/xchat.conf` (`network_server = 10.137.0.25`) and `/etc/resolv.conf` (`nameserver 10.137.0.25`) were still updated. The 9 `secure_update_open()` edge-case checks pass, including a symlinked parent directory and a `..` component that the live run didn't cover (log below).

Not tested: IPv6 rewrites (`/qubes-ip6`, `/qubes-gateway6`), because the qube had only IPv4 addresses in QubesDB.

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/README.md

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: base f4176a73 DEB, boot after an IP change (symlink followed, FIFO hang)</summary>

```text
=== Whonix/qubes-whonix#11 (base) 2026-12-13T00:31:24Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: b392e8c99823268eec6174476fe0cd23a01c4b82 (base: f4176a737239723554c20089e2cd3ddba7174264)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l qubes-whonix; sha256sum /usr/lib/qubes-whonix/replace-ips
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-=============================================================
ii  qubes-whonix   1:25.9-1     all          Qubes Configuration for Whonix-Gateway and Whonix-Workstation
83b9f878e2e271d63a91c5a8fc3e886328ef66547440c03caa9e35965da5d8d9  /usr/lib/qubes-whonix/replace-ips
[rc=0]
Original workstation IP: 10.137.0.26
[test-ws:root]$ printf 'root-secret-header\nws_ip = 10.137.0.26\ndefault_ws = 10.152.152.11\ndefault_gw = 10.152.152.10\n' > /rw/l5-victim.conf; chown root:root /rw/l5-victim.conf; chmod 600 /rw/l5-victim.conf; ls -la /rw/l5-victim.conf; sha256sum /rw/l5-victim.conf; cat /rw/l5-victim.conf
-rw------- 1 root root 93 Dec 13 00:31 /rw/l5-victim.conf
231c7e3f299b835bde8e170c98643fc92f45fe70f378d35da10b5ab530b742f2  /rw/l5-victim.conf
root-secret-header
ws_ip = 10.137.0.26
default_ws = 10.152.152.11
default_gw = 10.152.152.10
[rc=0]
[test-ws:user]$ mkdir -p ~/.xchat2 ~/.config/hexchat; rm -f ~/.xchat2/xchat.conf ~/.config/hexchat/hexchat.conf; ln -s /rw/l5-victim.conf ~/.xchat2/xchat.conf; mkfifo ~/.config/hexchat/hexchat.conf; ls -la ~/.xchat2/ ~/.config/hexchat/
/home/user/.config/hexchat/:
total 20
drwxr-xr-x. 2 user user 4096 Dec 13 00:31 .
drwxr-xr-x. 7 user user 4096 Dec 13 00:27 ..
-rw-r--r--. 1 user user  280 Oct 21  2015 ctcpreply.conf
prw-rw----  1 user user    0 Dec 13 00:31 hexchat.conf
-rw-r--r--. 1 user user  322 Oct 21  2015 ignore.conf
-rw-r--r--. 1 user user  188 Oct 21  2015 servlist.conf

/home/user/.xchat2/:
total 20
drwxr-xr-x.  2 user user 4096 Dec 13 00:31 .
drwx------. 15 user user 4096 Dec 13 00:27 ..
-rw-r--r--.  1 user user  280 Oct 21  2015 ctcpreply.conf
-rw-r--r--.  1 user user  322 Oct 21  2015 ignore.conf
-rw-r--r--.  1 user user  188 Oct 21  2015 servlist_.conf
lrwxrwxrwx   1 user user   18 Dec 13 00:31 xchat.conf -> /rw/l5-victim.conf
[rc=0]
$ stop_vm test-ws
[test-ws halted]
$ qvm-prefs test-ws ip 10.137.0.231
[rc=0]
$ boot_vm test-ws (2026-12-13T00:31:33Z)
[test-ws Running and qrexec verified at 2026-12-13T00:32:31Z]
boot_vm elapsed=58s
[test-ws:root]$ ip -4 -br addr show dev eth0; systemctl show -p ActiveState,SubState,ExecMainStatus qubes-whonix-postinit; ps -eo pid,etime,cmd | grep -E "replace-ip[s]|qubes-whonix-postini[t]" || echo "no hung replace-ips process"; journalctl -b -u qubes-whonix-postinit --no-pager -o cat | tail -n 25
eth0             UP             10.137.0.231/32 
ExecMainStatus=0
ActiveState=activating
SubState=start
    958       00:19 /bin/bash -e /usr/lib/qubes-whonix/init/qubes-whonix-postinit
    981       00:19 /usr/bin/python3 -Bsu /usr/lib/qubes-whonix/replace-ips
Starting qubes-whonix-postinit.service - Qubes-Whonix post init...
+ set -o errexit
+ set -o nounset
+ set -o pipefail
+ set -o errtrace
+ shopt -s inherit_errexit
+ shopt -s shift_verbose
+ test -f /run/qubes/this-is-templatevm
+ /usr/lib/qubes-whonix/replace-ips
/usr/lib/qubes-whonix/replace-ips INFO: START
INFO: Getting IPv4 address for Gateway: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip-gateway'
INFO: Getting IPv6 address for Gateway: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-gateway'
INFO: Getting IPv4 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip-local'
INFO: Getting IPv6 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-local'
INFO: whonix_gateway_ipv4_eth1_last    : 10.152.152.10
INFO: whonix_gateway_ipv6_eth1_last    : fd19:c33d:88bc::10
INFO: whonix_workstation_ipv4_eth0_last: 10.152.152.11
INFO: whonix_workstation_ipv6_eth0_last: fd19:c33d:88bc::11
INFO: qubes_ipv4_qubesdb_qubes_ip      : 10.137.0.231
INFO: qubes_ipv4_qubesdb_qubes_gateway : 10.137.0.25
Failed to read /qubes-ip6
WARNING: 'qubesdb-read /qubes-ip6' or 'qubesdb-read /qubes-gateway6' failed!
INFO: qubes_ipv6_qubesdb_qubes_ip6     : None
INFO: qubes_ipv6_qubesdb_qubes_gateway6: None
INFO: Whonix-Workstation, replacing IPv4 address(es) shown to Gateway: 'IPv4': filename from filelist updated : '/home/user/.xchat2/xchat.conf' '10.137.0.231'
[rc=0]
[test-ws:root]$ echo "--- /rw/l5-victim.conf after boot:"; ls -la /rw/l5-victim.conf; sha256sum /rw/l5-victim.conf; cat /rw/l5-victim.conf
--- /rw/l5-victim.conf after boot:
-rw------- 1 root root 92 Dec 13  2026 /rw/l5-victim.conf
5560c29526bb35965a9258aba684d7c3d8fd6ceaf8d9e6a6b5305372fe798471  /rw/l5-victim.conf
root-secret-header
ws_ip = 10.137.0.26
default_ws = 10.137.0.231
default_gw = 10.152.152.10
[rc=0]
[test-ws:root]$ pkill -9 -f /usr/lib/qubes-whonix/replace-ips 2>/dev/null || true; rm -f /home/user/.xchat2/xchat.conf /home/user/.config/hexchat/hexchat.conf /rw/l5-victim.conf
[rc=0]
$ stop_vm test-ws
[test-ws halted]
$ qvm-prefs -D test-ws ip
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/logs/before-base.log

</details>

<details><summary>After: head b392e8c9 DEB, boot after an IP change (symlink and FIFO refused)</summary>

```text
=== Whonix/qubes-whonix#11 (head) 2026-12-13T01:02:09Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: b392e8c99823268eec6174476fe0cd23a01c4b82 (base: f4176a737239723554c20089e2cd3ddba7174264)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[test-ws:root]$ dpkg -l qubes-whonix; sha256sum /usr/lib/qubes-whonix/replace-ips
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-=============================================================
ii  qubes-whonix   1:25.9-1     all          Qubes Configuration for Whonix-Gateway and Whonix-Workstation
3cca3cb7a8a2823cba0e576c1f90723576ea0e3af9da9e5b2fcab054a29393be  /usr/lib/qubes-whonix/replace-ips
[rc=0]
Original workstation IP: 10.137.0.26
[test-ws:root]$ printf 'root-secret-header\nws_ip = 10.137.0.26\ndefault_ws = 10.152.152.11\ndefault_gw = 10.152.152.10\n' > /rw/l5-victim.conf; chown root:root /rw/l5-victim.conf; chmod 600 /rw/l5-victim.conf; ls -la /rw/l5-victim.conf; sha256sum /rw/l5-victim.conf; cat /rw/l5-victim.conf
-rw------- 1 root root 93 Dec 13 01:02 /rw/l5-victim.conf
231c7e3f299b835bde8e170c98643fc92f45fe70f378d35da10b5ab530b742f2  /rw/l5-victim.conf
root-secret-header
ws_ip = 10.137.0.26
default_ws = 10.152.152.11
default_gw = 10.152.152.10
[rc=0]
[test-ws:user]$ mkdir -p ~/.xchat2 ~/.config/hexchat; rm -f ~/.xchat2/xchat.conf ~/.config/hexchat/hexchat.conf; ln -s /rw/l5-victim.conf ~/.xchat2/xchat.conf; mkfifo ~/.config/hexchat/hexchat.conf; ls -la ~/.xchat2/ ~/.config/hexchat/
/home/user/.config/hexchat/:
total 20
drwxr-xr-x. 2 user user 4096 Dec 13 01:02 .
drwxr-xr-x. 7 user user 4096 Dec 13 00:27 ..
-rw-r--r--. 1 user user  280 Oct 21  2015 ctcpreply.conf
prw-rw----  1 user user    0 Dec 13 01:02 hexchat.conf
-rw-r--r--. 1 user user  322 Oct 21  2015 ignore.conf
-rw-r--r--. 1 user user  188 Oct 21  2015 servlist.conf

/home/user/.xchat2/:
total 20
drwxr-xr-x.  2 user user 4096 Dec 13 01:02 .
drwx------. 15 user user 4096 Dec 13 00:27 ..
-rw-r--r--.  1 user user  280 Oct 21  2015 ctcpreply.conf
-rw-r--r--.  1 user user  322 Oct 21  2015 ignore.conf
-rw-r--r--.  1 user user  188 Oct 21  2015 servlist_.conf
lrwxrwxrwx   1 user user   18 Dec 13 01:02 xchat.conf -> /rw/l5-victim.conf
[rc=0]
$ stop_vm test-ws
[test-ws halted]
$ qvm-prefs test-ws ip 10.137.0.231
[rc=0]
$ boot_vm test-ws (2026-12-13T01:02:18Z)
[test-ws Running and qrexec verified at 2026-12-13T01:03:06Z]
boot_vm elapsed=48s
[test-ws:root]$ ip -4 -br addr show dev eth0; systemctl show -p ActiveState,SubState,ExecMainStatus qubes-whonix-postinit; ps -eo pid,etime,cmd | grep -E "replace-ip[s]|qubes-whonix-postini[t]" || echo "no hung replace-ips process"; journalctl -b -u qubes-whonix-postinit --no-pager -o cat | tail -n 25
eth0             UP             10.137.0.231/32 
ExecMainStatus=0
ActiveState=active
SubState=exited
no hung replace-ips process
/usr/lib/qubes-whonix/replace-ips INFO: START
INFO: Getting IPv4 address for Gateway: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip-gateway'
INFO: Getting IPv6 address for Gateway: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-gateway'
INFO: Getting IPv4 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip-local'
INFO: Getting IPv6 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-local'
INFO: whonix_gateway_ipv4_eth1_last    : 10.152.152.10
INFO: whonix_gateway_ipv6_eth1_last    : fd19:c33d:88bc::10
INFO: whonix_workstation_ipv4_eth0_last: 10.152.152.11
INFO: whonix_workstation_ipv6_eth0_last: fd19:c33d:88bc::11
INFO: qubes_ipv4_qubesdb_qubes_ip      : 10.137.0.231
INFO: qubes_ipv4_qubesdb_qubes_gateway : 10.137.0.25
Failed to read /qubes-ip6
WARNING: 'qubesdb-read /qubes-ip6' or 'qubesdb-read /qubes-gateway6' failed!
INFO: qubes_ipv6_qubesdb_qubes_ip6     : None
INFO: qubes_ipv6_qubesdb_qubes_gateway6: None
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/etc/resolv.conf' '10.137.0.25'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.xchat2/xchat.conf'
ERROR: IPv4: file existing but failed to open for reading: '/home/user/.config/hexchat/hexchat.conf'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/usr/libexec/helper-scripts/leak-tests/simple_ping.py' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/usr/share/anon-apps-config/kioslaverc' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': ip_file updated: '/var/cache/qubes-whonix/whonix-ip-gateway' '10.137.0.25'
/usr/lib/qubes-whonix/replace-ips INFO: END
Finished qubes-whonix-postinit.service - Qubes-Whonix post init.
[rc=0]
[test-ws:root]$ echo "--- /rw/l5-victim.conf after boot:"; ls -la /rw/l5-victim.conf; sha256sum /rw/l5-victim.conf; cat /rw/l5-victim.conf
--- /rw/l5-victim.conf after boot:
-rw------- 1 root root 93 Dec 13 01:02 /rw/l5-victim.conf
231c7e3f299b835bde8e170c98643fc92f45fe70f378d35da10b5ab530b742f2  /rw/l5-victim.conf
root-secret-header
ws_ip = 10.137.0.26
default_ws = 10.152.152.11
default_gw = 10.152.152.10
[rc=0]
[test-ws:root]$ pkill -9 -f /usr/lib/qubes-whonix/replace-ips 2>/dev/null || true; rm -f /home/user/.xchat2/xchat.conf /home/user/.config/hexchat/hexchat.conf /rw/l5-victim.conf
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/logs/after-head.log

</details>

<details><summary>Regression on head: regular ~/.xchat2/xchat.conf and /etc/resolv.conf updated</summary>

```text
=== Whonix/qubes-whonix#11 (head) normal-use regression 2026-12-13T01:48:04Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
[test-ws2:user]$ mkdir -p ~/.xchat2 && printf 'network_server = 10.152.152.10\ndcc_ip = %s\n' '10.137.0.26' > ~/.xchat2/xchat.conf && ls -la ~/.xchat2/xchat.conf && cat ~/.xchat2/xchat.conf
-rw-r--r--. 1 user user 52 Dec 13 01:48 /home/user/.xchat2/xchat.conf
network_server = 10.152.152.10
dcc_ip = 10.137.0.26
[rc=0]
$ stop_vm test-ws2
[test-ws2 halted]
$ qvm-prefs test-ws2 ip 10.137.0.232
[rc=0]
$ boot_vm test-ws2 (2026-12-13T01:48:12Z)
[test-ws2 Running and qrexec verified at 2026-12-13T01:49:01Z]
[test-ws2:root]$ systemctl is-active qubes-whonix-postinit; journalctl -b -u qubes-whonix-postinit --no-pager -o cat | tail -n 20; cat /etc/resolv.conf; ls -la /home/user/.xchat2/xchat.conf; cat /home/user/.xchat2/xchat.conf
active
INFO: Getting IPv6 address for Gateway: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-gateway'
INFO: Getting IPv4 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip-local'
INFO: Getting IPv6 address for Workstation: IP filename does not exist (returning default): '/var/cache/qubes-whonix/whonix-ip6-local'
INFO: whonix_gateway_ipv4_eth1_last    : 10.152.152.10
INFO: whonix_gateway_ipv6_eth1_last    : fd19:c33d:88bc::10
INFO: whonix_workstation_ipv4_eth0_last: 10.152.152.11
INFO: whonix_workstation_ipv6_eth0_last: fd19:c33d:88bc::11
INFO: qubes_ipv4_qubesdb_qubes_ip      : 10.137.0.232
INFO: qubes_ipv4_qubesdb_qubes_gateway : 10.137.0.25
Failed to read /qubes-ip6
WARNING: 'qubesdb-read /qubes-ip6' or 'qubesdb-read /qubes-gateway6' failed!
INFO: qubes_ipv6_qubesdb_qubes_ip6     : None
INFO: qubes_ipv6_qubesdb_qubes_gateway6: None
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/etc/resolv.conf' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/home/user/.xchat2/xchat.conf' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/usr/libexec/helper-scripts/leak-tests/simple_ping.py' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': filename from filelist updated : '/usr/share/anon-apps-config/kioslaverc' '10.137.0.25'
INFO: Whonix-Workstation, replacing IPv4 address(es) seen from Gateway: 'IPv4': ip_file updated: '/var/cache/qubes-whonix/whonix-ip-gateway' '10.137.0.25'
/usr/lib/qubes-whonix/replace-ips INFO: END
Finished qubes-whonix-postinit.service - Qubes-Whonix post init.
## Copyright (C) 2012 - 2025 ENCRYPTED SUPPORT LLC <adrelanos@whonix.org>
## See the file COPYING for copying conditions.

#### meta start
#### project Whonix
#### category networking and dns
#### description
## set <code>nameserver 10.152.152.10</code>
## This works different in Qubes-Whonix.
#### meta end

## IP HARDCODED unfortunately.
nameserver 10.137.0.25
nameserver fd19:c33d:88bc::10
-rw-r--r--. 1 user user 50 Dec 13 01:48 /home/user/.xchat2/xchat.conf
network_server = 10.137.0.25
dcc_ip = 10.137.0.26
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/logs/regression-normal-files.log

</details>

<details><summary>Unit checks: 9 secure_update_open() edge cases</summary>

```text
$ head_sha=b392e8c99823268eec6174476fe0cd23a01c4b82
$ python3 -m py_compile usr/lib/qubes-whonix/replace-ips -> OK
PASS 1/9: regular user-owned file read
PASS 2/9: regular user-owned file write+truncate
PASS 3/9: leaf symlink (r) rejected -> OSError
PASS 4/9: leaf symlink (w) rejected -> OSError
PASS 5/9: intermediate directory symlink rejected -> NotADirectoryError
PASS 6/9: FIFO (r) non-blocking rejected -> Unsafe home-directory update target: '/home/l5unit/fifo.conf'
PASS 7/9: FIFO (w) non-blocking rejected -> [Errno 6] No such device or address: 'fifo.conf'
PASS 8/9: root-owned file under /home rejected -> Unsafe home-directory update target: '/home/l5unit/rootowned.conf'
PASS 9/9: .. path component rejected -> Unsafe path components: '/home/l5unit/../l5unit/reg.conf'
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6231894643f731e1e3cd2fb5de27dd07f67bfc32/proofs/Whonix__qubes-whonix__11/logs/unit-ci.log

</details>

Written with AI assistance.
