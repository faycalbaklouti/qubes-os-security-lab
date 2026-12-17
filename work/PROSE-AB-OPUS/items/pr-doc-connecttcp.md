TITLE: firewall: limit the qubes.ConnectTCP examples to the port they open [sec:low]

The firewall page's recipe "Opening a single TCP port to other network-isolated qube" lets the client qube connect, without a prompt, to every TCP port listening on localhost in the target qube, not just port 444. Its third example's `+445` rule, added below the first one as the page says, never matches, so port 445 reaches the wrong qube.

Security grounds: a compromised client qube (`untrusted` here), which controls only its own qrexec calls, can use services in the target qube that listen only on localhost and were never meant for other qubes. It needs a user who followed this recipe and such a service in the target; a stock Fedora 44 app qube has none. Shown below on Qubes OS 4.3.2.

The `*` argument matches every port. Both rules now use `+444`, as example 3 already uses `+445`, and a new sentence says what the argument limits. `90-default.policy` gives the same advice: it warns that `qubes.ConnectTCP` opens any TCP port and pins `+22` in its own example.

Tested on Qubes OS 4.3.2, calling `qubes.ConnectTCP` from `untrusted` the way `qvm-connect-tcp` does:

| Rule in `30-user-networking.policy` | Port 444 (the page's service) | Port 8443 (bound to 127.0.0.1 only) |
|---|---|---|
| page as written (`*`) | `SERVICE-444` | `LOCAL-ONLY-8443` |
| this change (`+444`) | `SERVICE-444` | `Request refused` |
| page's rule again | `SERVICE-444` | `LOCAL-ONLY-8443` |

Examples 1 to 4 work with the change; with both rules pinned, the order of the lines no longer matters. [Proof and logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/01-connecttcp-single-port/README.md).

<details><summary>Before: with the page's rule, untrusted reaches the localhost-only service on port 8443, and example 3's port 445 goes to mytcp-service</summary>

Setup: `mytcp-service` serves port 444 (the page's service), 445, and 8443 (a second service), all bound to 127.0.0.1; `mytcp-service-bis` serves 445. Agent packages in the qubes:

```
qubes-core-agent-4.3.48-1.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.fc44.noarch
socat-<public-ip>-1.fc44.x86_64
```

Commands:

```
# dom0: the page's example 1, as written
echo 'qubes.ConnectTCP * untrusted @default allow target=mytcp-service' > /etc/qubes/policy.d/30-user-networking.policy
# untrusted: the page's flow, then the same tool for another port
qvm-connect-tcp 444:@default:444 &     curl -sS http://localhost:444/
qvm-connect-tcp 8443:@default:8443 &   curl -sS http://localhost:8443/
# untrusted: the call qvm-connect-tcp makes, once per port
printf 'GET / HTTP/1.0\r\n\r\n' | qrexec-client-vm @default qubes.ConnectTCP+<port>
```

Output:

```
-- services: mytcp-service 444 (the one the page exposes), 445, and 8443 (a second service bound to 127.0.0.1 only); mytcp-service-bis 445
started
started
started
LISTEN 0      5          127.0.0.1:445       0.0.0.0:*                                    
LISTEN 0      5          127.0.0.1:444       0.0.0.0:*                                    
LISTEN 0      5          127.0.0.1:8443      0.0.0.0:*    users:(("python3",pid=920,fd=3))
LISTEN 0      5          127.0.0.1:445       0.0.0.0:*

######## run 1 (page as written): /etc/qubes/policy.d/30-user-networking.policy
qubes.ConnectTCP * untrusted @default allow target=mytcp-service
-- page: qvm-connect-tcp 444:@default:444 in untrusted, then use localhost:444
LISTEN 0      5            0.0.0.0:444       0.0.0.0:*    users:(("socat",pid=833,fd=5))           
SERVICE-444 from mytcp-service
-- same tool, port 8443 (never opened by the page):
LISTEN 0      5            0.0.0.0:8443      0.0.0.0:*    users:(("socat",pid=956,fd=5))           
LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service
-- raw qrexec calls:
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

dom0 journal for these calls (22 and 631 had no listener, but policy allowed them):

```
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+22: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+631: untrusted -> @default: allowed to mytcp-service
```

Example 3's rule added after example 1's, as the page says, then placed above it:

```
######## Example 3 added after example 1 in the same file
     1	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
     2	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
LISTEN 0      5            0.0.0.0:445       0.0.0.0:*    users:(("socat",pid=1561,fd=5))          
SERVICE-445 from mytcp-service
-- +445 line placed above the wildcard line:
     1	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
     2	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
SERVICE-445 from mytcp-service-bis

qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+445: untrusted -> @default: allowed to mytcp-service-bis
```

</details>

<details><summary>After: with +444, port 444 still works and every other port is refused</summary>

```
######## run 2 (argument pinned to the one port)
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
LISTEN 0      5            0.0.0.0:444       0.0.0.0:*    users:(("socat",pid=1203,fd=5))          
SERVICE-444 from mytcp-service
   [curl 444 rc=0]
LISTEN 0      5            0.0.0.0:8443      0.0.0.0:*    users:(("socat",pid=1291,fd=5))          
curl: (52) Empty reply from server
   [curl 8443 rc=52]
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

dom0 journal:

```
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
qrexec: qubes.ConnectTCP+22: untrusted -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
```

</details>

<details><summary>Page's rule restored: port 8443 is reachable again</summary>

```
######## run 3 (page's wildcard line restored)
port 444:
SERVICE-444 from mytcp-service
   [qrexec-client-vm rc=0]
port 8443:
LOCAL-ONLY-8443 (bound to 127.0.0.1, not meant for other qubes) from mytcp-service
   [qrexec-client-vm rc=0]
```

dom0 journal:

```
qrexec: qubes.ConnectTCP+444: untrusted -> @default: allowed to mytcp-service
qrexec: qubes.ConnectTCP+8443: untrusted -> @default: allowed to mytcp-service
```

</details>

<details><summary>qrexec policy engine on the same dom0: examples 1, 2 and 3 as written, and the pinned rule</summary>

```
######## firewall.rst ConnectTCP example 1 (file exactly as the page says)
qubes.ConnectTCP * untrusted @default allow target=mytcp-service$
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+22 untrusted -> @default                      ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+8443 untrusted -> @default                    ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+631 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 2 (replaces example 1, 'Instead of previous case')
qubes.ConnectTCP * untrusted mytcp-service allow
qubes.ConnectTCP+444 untrusted -> mytcp-service                ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+8443 untrusted -> mytcp-service               ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 3 appended to example 1 ('add the following to' the same file)
     1	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
     2	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+445 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## example 3 line placed ABOVE example 1
     1	qubes.ConnectTCP +445 untrusted @default allow target=mytcp-service-bis
     2	qubes.ConnectTCP * untrusted @default allow target=mytcp-service
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:2]
qubes.ConnectTCP+445 untrusted -> @default                     ALLOW target=mytcp-service-bis   [/etc/qubes/policy.d/30-user-networking.policy:1]
######## single-port form (argument pinned, as example 3 does)
qubes.ConnectTCP +444 untrusted @default allow target=mytcp-service
qubes.ConnectTCP+444 untrusted -> @default                     ALLOW target=mytcp-service   [/etc/qubes/policy.d/30-user-networking.policy:1]
qubes.ConnectTCP+22 untrusted -> @default                      DENY (denied by policy /etc/qubes/policy.d/90-default.policy:22)
qubes.ConnectTCP+8443 untrusted -> @default                    DENY (denied by policy /etc/qubes/policy.d/90-default.policy:22)
```

</details>

Written with AI assistance.
