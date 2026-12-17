The firewall page's recipe for opening one TCP port to another qube opens every port: with its `*` argument, the client qube can reach any localhost service in the target qube.

Security grounds: the client qube, which the page calls `untrusted` and which controls only its own qrexec calls, reaches every local service of `mytcp-service` through a dom0 policy line meant to open one port. This needs the recipe and a second service in that qube; a stock app qube runs none. Shown on Qubes OS 4.3.2: a service on port 8443, named in no policy line, answered.

This pins examples 1 and 2 to `+444`, as example 3 pins `+445`. On Qubes OS 4.3.2, port 8443 answered with `*` and was refused with `+444`; examples 2 to 4 work. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c27db46c60a208137c954699a2ad5b4ec312f7f6/proofs/QubesOS__qubes-doc__connecttcp-single-port/README.md

<details><summary>Page as written: port 8443 is reached, and example 3's port 445 goes to mytcp-service</summary>

```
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
LISTEN 0      4096   127.0.0.53%lo:53 0.0.0.0:* users:(("systemd-resolve",pid=278,fd=15))
LISTEN 0      4096      127.0.0.54:53 0.0.0.0:* users:(("systemd-resolve",pid=278,fd=17))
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
2026/12/14 11:57:40 socat[924] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:57:41 socat[956] W exiting on signal 15
[qvm-run rc=0]
--- now a port the page never mentions:
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 11:57:41 socat[982] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[qrexec-client-vm exit 0]
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+22
[qrexec-client-vm exit 125]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:57:37 (qrexec policy decisions):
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
2026/12/14 11:57:45 socat[1028] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Binding TCP 'mytcp-service:8443' to 'localhost:18443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 11:57:46 socat[1055] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:57:43 (qrexec policy decisions):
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
2026/12/14 11:57:50 socat[1091] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:57:52 socat[1123] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:57:47 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>With this change: port 8443 is refused, and examples 1 to 4 work</summary>

```
######## With this change: example 1 (+444)
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:57:56 socat[1156] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:57:57 socat[1188] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
Request refused
2026/12/14 11:57:59 socat[1222] E read(5, 0x5abcfefc7000, 8192): Connection reset by peer
2026/12/14 11:57:59 socat[1222] W waitpid(): child 1223 exited with status 126
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 11:57:59 socat[1214] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
Request refused
[qrexec-client-vm exit 126]
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+22
Request refused
[qrexec-client-vm exit 126]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:57:53 (qrexec policy decisions):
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
2026/12/14 11:58:02 socat[1260] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 18443:mytcp-service:8443 ; curl http://localhost:18443/
Binding TCP 'mytcp-service:8443' to 'localhost:18443'...
Request refused
2026/12/14 11:58:02 socat[1292] E read(5, 0x5d60ebd72000, 8192): Connection reset by peer
2026/12/14 11:58:02 socat[1292] W waitpid(): child 1293 exited with status 126
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 11:58:02 socat[1287] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:58:00 (qrexec policy decisions):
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
2026/12/14 11:58:07 socat[1320] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp ::444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:58:08 socat[1352] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
Request refused
2026/12/14 11:58:08 socat[1383] W waitpid(): child 1384 exited with status 126
2026/12/14 11:58:08 socat[1383] E read(5, 0x5ec5fb8f0000, 8192): Connection reset by peer
curl: (52) Empty reply from server
[curl exit 52]
2026/12/14 11:58:08 socat[1378] W exiting on signal 15
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:58:04 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service-bis
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22

######## With this change: example 4 (permanent binding with systemd), under example 1's line
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
[wrote /rw/config/my-tcp-service.socket rc=0]
[wrote /rw/config/my-tcp-service@.service rc=0]
--- the page's rc.local lines, run by hand as root in untrusted:
active
[qvm-run rc=0]
--- [user@untrusted]$ curl http://localhost:444/
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
[qvm-run rc=0]
units-removed
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:58:09 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>Change reverted: port 8443 is reached again</summary>

```
######## Change reverted: the page's example 1 line again
--- /etc/qubes/policy.d/30-user-networking.policy now contains:
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
--- [user@untrusted]$ qvm-connect-tcp 444:@default:444 ; curl http://localhost:444/
Binding TCP '@default:444' to 'localhost:444'...
SERVICE-444 on mytcp-service (the service the page opens)
[curl exit 0]
2026/12/14 11:58:17 socat[1627] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ qvm-connect-tcp 8443:@default:8443 ; curl http://localhost:8443/
Binding TCP '@default:8443' to 'localhost:8443'...
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[curl exit 0]
2026/12/14 11:58:18 socat[1653] W exiting on signal 15
[qvm-run rc=0]
--- [user@untrusted]$ printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+8443
OTHER-8443 on mytcp-service (second service, 127.0.0.1 only, not mentioned in any policy line)
[qrexec-client-vm exit 0]
[qvm-run rc=0]
--- dom0 journal since 2026-12-14 11:58:14 (qrexec policy decisions):
    qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
    qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
```

</details>

Written with AI assistance.
