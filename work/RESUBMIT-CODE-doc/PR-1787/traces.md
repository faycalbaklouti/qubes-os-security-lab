<details><summary>Page as written: port 8443 is reached under example 1 and example 2, and example 3's port 445 goes to mytcp-service</summary>

```
######## Environment
dom0, boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, 2026-12-14T15:04:59Z
Qubes release 4.3.2 (R4.3)
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
enabled dom0 repositories: [qubes-dom0-current] 
xen_extra              : .6 xen_version            : 4.19.6 
KSM run flag: 0
--- shipped default for this service (90-default.policy):
17-# WARNING: The qubes.ConnectTCP service is dangerous and allows any
18-# qube to access any other qube TCP port. It should be restricted
19-# only to restricted qubes. This is why the default policy is 'deny'
20-
21-# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny

######## The page's three qubes (throwaway app qubes, no net qube)
start untrusted rc=0
start mytcp-service rc=0
start mytcp-service-bis rc=0
mytcp-service|Running|AppVM|fedora-44-xfce|-
mytcp-service-bis|Running|AppVM|fedora-44-xfce|-
untrusted|Running|AppVM|fedora-44-xfce|-
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-qrexec-4.3.15-1.fc44.x86_64
socat-<public-ip>-1.fc44.x86_64
lrwxrwxrwx. 1 root root 18 Sep 15 00:00 /etc/qubes-rpc/qubes.ConnectTCP -> /dev/tcp/127.0.0.1

######## TCP listeners in the stock mytcp-service qube, before the test starts any service (ss -Hltnp, as root)
LISTEN 0      4096      127.0.0.54:53 0.0.0.0:* users:(("systemd-resolve",pid=283,fd=17))
LISTEN 0      4096   127.0.0.53%lo:53 0.0.0.0:* users:(("systemd-resolve",pid=283,fd=15))
[rc=0]

######## Test services (python3 -m http.server, all bound to 127.0.0.1)
LISTEN 0      5          127.0.0.1:444 0.0.0.0:*
LISTEN 0      5          127.0.0.1:8443 0.0.0.0:*
LISTEN 0      5          127.0.0.1:445  0.0.0.0:*
LISTEN 0      5          127.0.0.1:445 0.0.0.0:*

######## Page as written: example 1
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:33 socat[727] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:35 socat[788] W exiting on signal 15
[qvm-run rc=0]
--- now a port the page never mentions:
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 15:05:35 socat[842] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[qrexec-client-vm exit 0]
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+22
[qrexec-client-vm exit 125]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:30 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+22: untrusted -> @default: allowed to mytcp-service

######## Page as written: example 2 (in place of example 1's line)
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 10444:mytcp-service:444 ; curl http://localhost:10444/
Binding TCP 'mytcp-service:444' to 'localhost:10444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:40 socat[969] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Binding TCP 'mytcp-service:8443' to 'localhost:18443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 15:05:40 socat[1027] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:37 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> mytcp-service: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> mytcp-service: allowed to mytcp-service

######## Page as written: example 3's +445 line added after example 1's line
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
--- [user@untrusted]$ qvm-connect-tcp ::445 ; curl http://localhost:445/
Binding TCP '@default:445' to 'localhost:445'...
SERVICE-445 on mytcp-service (not the qube example 3 names for port 445)
[curl exit 0]
2026/12/14 15:05:44 socat[1088] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:46 socat[1148] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:41 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>With this change: port 8443 is refused under both rules, and examples 1 to 4 work</summary>

```
######## With this change: example 1 (+444)
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:50 socat[1209] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:51 socat[1269] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
Request refused
2026/12/14 15:05:52 socat[1328] W waitpid(): child 1329 exited with status 126
2026/12/14 15:05:52 socat[1328] E read(5, 0x57ff85f85000, 8192): Connection reset by peer
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 15:05:52 socat[1323] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
Request refused
[qrexec-client-vm exit 126]
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+22
Request refused
[qrexec-client-vm exit 126]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:47 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
    qrexec: qubes.ConnectTCP+22: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

######## With this change: example 2 (+444)
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 10444:mytcp-service:444 ; curl http://localhost:10444/
Binding TCP 'mytcp-service:444' to 'localhost:10444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:05:55 socat[1450] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Binding TCP 'mytcp-service:8443' to 'localhost:18443'...
Request refused
2026/12/14 15:05:56 socat[1510] E read(5, 0x579635cff000, 8192): Connection reset by peer
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 15:05:56 socat[1505] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:53 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> mytcp-service: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> mytcp-service: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

######## With this change: example 1, then example 3's +445 line after it
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
--- [user@untrusted]$ qvm-connect-tcp ::445 ; curl http://localhost:445/
Binding TCP '@default:445' to 'localhost:445'...
SERVICE-445 on mytcp-service-bis (the qube example 3 names for port 445)
[curl exit 0]
2026/12/14 15:06:00 socat[1566] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:06:01 socat[1626] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
Request refused
2026/12/14 15:06:01 socat[1685] E read(5, 0x58befccb9000, 8192): Connection reset by peer
2026/12/14 15:06:01 socat[1685] W waitpid(): child 1686 exited with status 126
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 15:06:01 socat[1680] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:05:57 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service-bis
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

######## With this change: example 4 (permanent binding with systemd), under example 1's line
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
[wrote /rw/config/my-tcp-service.socket rc=0]
[wrote /rw/config/my-tcp-service@.service rc=0]
--- the page's three lines appended to /rw/config/rc.local in untrusted:
[appended rc=0]
-rwxr-xr-x. 1 root root 670 Dec 14 15:06 /rw/config/rc.local
cp -r /rw/config/my-tcp-service.socket /rw/config/my-tcp-service@.service /lib/systemd/system/
systemctl daemon-reload
systemctl start my-tcp-service.socket
[qvm-run rc=0]
--- restart untrusted (the page: after a first reboot)
shutdown rc=0
start rc=0
--- [user@untrusted]$ systemctl is-active my-tcp-service.socket ; curl http://localhost:444/
active
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
[qvm-run rc=0]
units-removed
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:06:16 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>Change reverted: port 8443 is reached again, and port 445 goes to mytcp-service again</summary>

```
######## Change reverted: the page's example 1 line again
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 15:06:21 socat[879] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 15:06:21 socat[933] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[qrexec-client-vm exit 0]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:06:18 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service

######## Change reverted: the page's example 2 line again
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted mytcp-service allow
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Binding TCP 'mytcp-service:8443' to 'localhost:18443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 15:06:25 socat[1024] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:06:23 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+8443: untrusted -> mytcp-service: allowed to mytcp-service

######## Change reverted: example 3's +445 line after the page's example 1 line again
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
--- [user@untrusted]$ qvm-connect-tcp ::445 ; curl http://localhost:445/
Binding TCP '@default:445' to 'localhost:445'...
SERVICE-445 on mytcp-service (not the qube example 3 names for port 445)
[curl exit 0]
2026/12/14 15:06:29 socat[1085] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 15:06:26 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>Documentation build: 0 warnings on main and with this change</summary>

```
Read the Docs builds this repository with Python 3.13, the pinned requirements.txt and warnings as errors (.readthedocs.yaml: fail_on_warning).
The same two commands, in a docker.io/library/python:3.13 container, 2026-12-14T16:17:18Z:
    python -m pip install --exists-action=w --no-cache-dir -r requirements.txt
    python -m sphinx -T -W --keep-going -b html -d <out>/doctrees -D language=en . <out>/html
Python 3.13.18
pip install exit 0
sphinx-build 8.1.3
qubes-doc main (43dfee9c, tree 1e5be77f): sphinx -W exit 0, WARNING/ERROR lines: 0, html pages: 205
this change (a7918c81, tree a2102025): sphinx -W exit 0, WARNING/ERROR lines: 0, html pages: 205
last lines of the build log of this change:
    build succeeded.
    
    The HTML pages are in <out>/html.
sphinx-lint 1.1.0 on user/security-in-qubes/firewall.rst: main: No problems found. This change: No problems found.
policy lines in the built firewall.html of this change:
    qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
    qubes.ConnectTCP +444 untrusted mytcp-service allow
    qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
```

</details>
