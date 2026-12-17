TITLE: firewall: single TCP port examples open every port of the target qube [sec:low]

The firewall page's examples under "Opening a single TCP port to other network-isolated qube" let the client qube reach every TCP service that listens on localhost in the target qube, not only port 444. Example 3's rule for port 445 also never matches when it is added below example 1's line, so port 445 reaches the wrong qube.

Security grounds: a compromised client qube (the page's `untrusted`), controlling only its own qrexec calls, can connect to other localhost services of the target qube, across the qrexec policy between two qubes. Precondition: the user followed this recipe and the target runs another TCP service; a stock Fedora 44 app qube has none. Shown on Qubes OS 4.3.2: a second service on port 8443 answered `untrusted`.

Examples 1 and 2 use `*` as the `qubes.ConnectTCP` argument, which matches any port. Both now use `+444`, the way example 3 and the example in `90-default.policy` already pin a port, and one added sentence says what the argument limits.

Tested on Qubes OS 4.3.2 (qubes-core-qrexec-dom0 4.3.15-1) with the page's qube names:

| Line in `30-user-networking.policy` | `untrusted` to port 444 | `untrusted` to a second service on 127.0.0.1:8443 |
|---|---|---|
| `*` (page as written) | answers | answers |
| `+444` (this change) | answers | `Request refused` |
| `*` restored | answers | answers |

The section's four examples work with `+444`. The traces below are from a nested run; the bare-metal run is in the [record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/01-connecttcp-single-port/README.md).

<details><summary>Before (page as written, *): untrusted reaches port 444 and a second service on 127.0.0.1:8443, and the policy also allows ports 22 and 631</summary>

These traces are from a run on Qubes OS 4.3.2 nested in KVM. The bare-metal run of the same steps is [logs/f01-connecttcp.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/01-connecttcp-single-port/logs/f01-connecttcp.txt) in the record. All commands run in dom0. The two helpers of the test script:

```text
probe() { # $1 = port; the call qvm-connect-tcp makes, done directly with qrexec-client-vm
  qvm-run -p untrusted "printf 'GET / HTTP/1.0\r\n\r\n' | timeout 20 qrexec-client-vm @default qubes.ConnectTCP+$1 2>&1 | tail -n 1; echo \"   [qrexec-client-vm rc=\${PIPESTATUS[1]}]\"" < /dev/null
}
fwd() { # $1 = qvm-connect-tcp argument; start it in the background in untrusted (as root, ports < 1024)
  qvm-run -p -u root untrusted "pkill -f 'qvm-connect-tcp' ; pkill -f 'socat TCP-LISTEN' ; (setsid qvm-connect-tcp $1 </dev/null >/tmp/ct.log 2>&1 &); sleep 3; ss -ltnp | grep socat" < /dev/null
}
```

Setup: `mytcp-service` serves port 444 (the one the page opens), port 445, and a second service on 127.0.0.1:8443; `mytcp-service-bis` serves port 445.

```text
[dom0]$ for q in mytcp-service untrusted; do echo "-- $q"; qvm-run -p $q 'echo boot_id=$(cat /proc/sys/kernel/random/boot_id); rpm -q qubes-core-agent qubes-core-agent-networking socat; f=$(ls /etc/qubes-rpc/qubes.ConnectTCP /usr/lib/qubes-rpc/qubes.ConnectTCP /usr/libexec/qubes-rpc/qubes.ConnectTCP 2>/dev/null | head -1); echo "service file: $f"; cat $f; command -v qvm-connect-tcp' < /dev/null; done
-- mytcp-service
boot_id=56ba7a1e-4e85-41a6-a473-c31ea26ed0c2
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
socat-<public-ip>-1.fc44.x86_64
service file: /etc/qubes-rpc/qubes.ConnectTCP
/usr/bin/qvm-connect-tcp
cat: /etc/qubes-rpc/qubes.ConnectTCP: No such file or directory
-- untrusted
boot_id=5650f4d4-ae4e-4d7b-b0bc-762672e1a4f4
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
socat-<public-ip>-1.fc44.x86_64
service file: /etc/qubes-rpc/qubes.ConnectTCP
cat: /etc/qubes-rpc/qubes.ConnectTCP: No such file or directory
/usr/bin/qvm-connect-tcp
[dom0]$ qvm-run -p -u root mytcp-service 'mkdir -p /srv/p444 /srv/p445 && echo "SERVICE-444 from $(hostname)" > /srv/p444/index.html && echo "SERVICE-445 from $(hostname)" > /srv/p445/index.html; ss -ltn | grep -q "127.0.0.1:444 " || (setsid python3 -m http.server 444 --bind 127.0.0.1 --directory /srv/p444 </dev/null >/tmp/p444.log 2>&1 &); ss -ltn | grep -q "127.0.0.1:445 " || (setsid python3 -m http.server 445 --bind 127.0.0.1 --directory /srv/p445 </dev/null >/tmp/p445.log 2>&1 &); echo started' < /dev/null
started
[dom0]$ qvm-run -p -u user mytcp-service 'mkdir -p ~/p8443 && echo "LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from $(hostname)" > ~/p8443/index.html; ss -ltn | grep -q "127.0.0.1:8443 " || (setsid python3 -m http.server 8443 --bind 127.0.0.1 --directory ~/p8443 </dev/null >/tmp/p8443.log 2>&1 &); echo started' < /dev/null
started
[dom0]$ qvm-run -p -u root mytcp-service-bis 'mkdir -p /srv/p445 && echo "SERVICE-445 from $(hostname)" > /srv/p445/index.html; ss -ltn | grep -q "127.0.0.1:445 " || (setsid python3 -m http.server 445 --bind 127.0.0.1 --directory /srv/p445 </dev/null >/tmp/p445.log 2>&1 &); echo started' < /dev/null
started
[dom0]$ qvm-run -p mytcp-service 'ss -ltnp | grep -E ":(444|445|8443) "' < /dev/null
LISTEN 0      5          127.0.0.1:445       0.0.0.0:*
LISTEN 0      5          127.0.0.1:444       0.0.0.0:*
LISTEN 0      5          127.0.0.1:8443      0.0.0.0:*    users:(("python3",pid=920,fd=3))
[dom0]$ qvm-run -p mytcp-service-bis 'ss -ltnp | grep -E ":445 "' < /dev/null
LISTEN 0      5          127.0.0.1:445       0.0.0.0:*
```

The page's line, then the page's own step and the same step for a port the page never opens:

```text
[dom0]$ F=/etc/qubes/policy.d/30-user-networking.policy
[dom0]$ printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat $F
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
[dom0]$ fwd 444:@default:444
LISTEN 0      5            0.0.0.0:444       0.0.0.0:*    users:(("socat",pid=833,fd=5))
[dom0]$ qvm-run -p untrusted 'curl -sS -m 20 http://localhost:444/' < /dev/null
SERVICE-444 from mytcp-service
[dom0]$ fwd 8443:@default:8443
LISTEN 0      5            0.0.0.0:8443      0.0.0.0:*    users:(("socat",pid=956,fd=5))
[dom0]$ qvm-run -p untrusted 'curl -sS -m 20 http://localhost:8443/' < /dev/null
LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service
[dom0]$ for p in 444 8443 22 631; do echo "port $p:"; probe $p; done
port 444:
SERVICE-444 from mytcp-service
   [qrexec-client-vm rc=0]
port 8443:
LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service
   [qrexec-client-vm rc=0]
port 22:
   [qrexec-client-vm rc=125]
port 631:
   [qrexec-client-vm rc=125]
```

Nothing listens on ports 22 and 631 in `mytcp-service`, so those two connections fail (rc=125). dom0's qrexec log shows that the policy allowed them (`journalctl --since "-15min" -o cat | grep -E "qubes.ConnectTCP"`, taken at the end of the run):

```text
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+22: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+631: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>After (+444): the page's flow on port 444 still works, ports 8443 and 22 are refused</summary>

```text
[dom0]$ printf 'qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service\n' > $F; cat $F
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
[dom0]$ fwd 444:@default:444; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:444/; echo "   [curl 444 rc=$?]"' < /dev/null
LISTEN 0      5            0.0.0.0:444       0.0.0.0:*    users:(("socat",pid=1203,fd=5))
SERVICE-444 from mytcp-service
   [curl 444 rc=0]
[dom0]$ fwd 8443:@default:8443; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:8443/; echo "   [curl 8443 rc=$?]"' < /dev/null
LISTEN 0      5            0.0.0.0:8443      0.0.0.0:*    users:(("socat",pid=1291,fd=5))
curl: (52) Empty reply from server
   [curl 8443 rc=52]
[dom0]$ for p in 444 8443 22; do echo "port $p:"; probe $p; done
port 444:
SERVICE-444 from mytcp-service
   [qrexec-client-vm rc=0]
port 8443:
Request refused
   [qrexec-client-vm rc=126]
port 22:
Request refused
   [qrexec-client-vm rc=126]
```

dom0's qrexec log for these calls:

```text
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
qrexec: qubes.ConnectTCP+22: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
```

</details>

<details><summary>Page's line restored (*): the second service on port 8443 answers again</summary>

```text
[dom0]$ printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F
[dom0]$ for p in 444 8443; do echo "port $p:"; probe $p; done
port 444:
SERVICE-444 from mytcp-service
   [qrexec-client-vm rc=0]
port 8443:
LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service
   [qrexec-client-vm rc=0]
```

dom0's qrexec log for these calls:

```text
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>Example 3 as the page describes it (before): port 445 goes to mytcp-service, not to mytcp-service-bis</summary>

The `+445` line added below example 1's line, as the page says, and then the two lines swapped:

```text
[dom0]$ printf 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service\nqubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\n' > $F; cat -n $F
     1	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
     2	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
[dom0]$ fwd ::445; qvm-run -p untrusted 'curl -sS -m 20 http://localhost:445/' < /dev/null
LISTEN 0      5            0.0.0.0:445       0.0.0.0:*    users:(("socat",pid=1561,fd=5))
SERVICE-445 from mytcp-service
[dom0]$ printf 'qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis\nqubes.ConnectTCP * untrusted @default allow target=mytcp-service\n' > $F; cat -n $F
     1	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
     2	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
[dom0]$ qvm-run -p untrusted 'curl -sS -m 20 http://localhost:445/' < /dev/null
SERVICE-445 from mytcp-service-bis
```

dom0's qrexec log for these two calls:

```text
qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service-bis
```

</details>

<details><summary>qrexec policy engine on the same lines, including example 2's: * allows every port, +444 only port 444</summary>

Each request is evaluated against the dom0 policy with `qrexec.policy.parser.FilePolicy`, read-only ([pol.py](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/01-connecttcp-single-port/scripts/pol.py) in the record). The bracket names the policy line that decided.

```text
######## firewall.rst ConnectTCP example 1 (file exactly as the page says)
qubes.ConnectTCP * untrusted @default allow target=mytcp-service$
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+22 untrusted -> @default                      ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+8443 untrusted -> @default                    ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+631 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 2 (replaces example 1, 'Instead of previous case')
qubes.ConnectTCP * untrusted mytcp-service allow
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.ConnectTCP+444 untrusted -> mytcp-service                ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+8443 untrusted -> mytcp-service               ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 3 appended to example 1 ('add the following to' the same file)
     1	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
     2	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+445 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 3 line placed ABOVE example 1
     1	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
     2	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:2]
qubes.ConnectTCP+445 untrusted -> @default                     ALLOW target=mytcp-service-bis   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## single-port form (argument pinned, as example 3 does)
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+22 untrusted -> @default                      DENY (denied by policy /etc/qubes/policy.d/90-default.policy:22)
qubes.ConnectTCP+8443 untrusted -> @default                    DENY (denied by policy /etc/qubes/policy.d/90-default.policy:22)
```

</details>

Written with AI assistance.
