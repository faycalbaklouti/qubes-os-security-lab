Adds an explicit default-deny policy rule for `qubes.ConnectUDP` (matching `qubes.ConnectTCP`), as the policy companion to QubesOS/qubes-core-agent-linux#703.

- Denies VM-to-VM and VM-to-`dom0` `qubes.ConnectUDP` by default without adding any allow rule or `dom0` service.
- Prevents a later wildcard `allow` rule from matching `qubes.ConnectUDP`, while keeping earlier administrator `allow` rules working.

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qrexec 4.3.15), with the real `qubes.ConnectUDP` service and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703 in both qubes. A qube without a NetVM forwarded DNS queries to a test resolver in another qube. The PR commit was cherry-picked onto `v4.3.53` (the policy lines are identical, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/96ebb97936247408b6c9b046cd33b8de439a3790/proofs/QubesOS__qubes-core-admin__997/backport-equivalence.txt)) and installed as a `qubes-core-dom0` RPM.

| Policy | Stock `qubes-core-dom0` 4.3.53 | With this PR |
|---|---|---|
| No rule for `qubes.ConnectUDP` | refused | refused |
| Late `qubes.ConnectUDP * @anyvm @anyvm allow` in `95-*.policy` | **allowed**, DNS answered | refused |
| Earlier `qubes.ConnectUDP +53 client server allow` | allowed, 200/200 answered | allowed, 200/200 answered |
| Port not in that rule (`+5353`) | refused | refused |
| `qvm-connect-tcp` (`qubes.ConnectTCP +2222`) | works | works |

The late wildcard rule, before and after:

```
# stock 4.3.53
DNS example.org -> id ok answers 1 A 192.0.2.80
forwarder processes still running: 1
# with this PR
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
```

An earlier policy-evaluator test of the same cases is in [this gist](https://gist.github.com/faycalbaklouti/3385e8723aa8c5c6ce40d908318c2c96). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3155692390). Full logs and the package swap record: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/96ebb97936247408b6c9b046cd33b8de439a3790/proofs/QubesOS__qubes-core-admin__997/README.md). Qube names in the traces are shortened to `test-*`.

<details><summary>Before: stock qubes-core-dom0 4.3.53 policy</summary>

```

### run stock-dom0: template test-t703  [2026-12-12T18:19:58Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
Error setting property netvm (but VM created): Can't set netvm to non-existing qube sys-firewall
qubes-core-agent-4.3.48-1.pr703.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.pr703.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
lrwxrwxrwx. 1 root root     34 Dec 12 10:05 /etc/qubes-rpc/qubes.ConnectUDP -> /usr/lib/qubes/connect-udp-service
-rwxr-xr-x. 1 root root 704184 Dec 12 10:05 /usr/bin/qvm-connect-udp
64d61d8d92776e892ec8fdae8355faf612ad50c10df129091181b56e07cf0271  /usr/bin/qvm-connect-udp
2100f93799b0caef331619c4a1ba0407220cd5140eac1acf3118e79e88cc5d7c  /usr/lib/qubes/connect-udp-service
(client has no NetVM)
UNCONN 0      0          127.0.0.1:53        0.0.0.0:*   
ok

### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T18:20:15Z]
783 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 2: late wildcard rule in /etc/qubes/policy.d/95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T18:20:28Z]
864 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
forwarder processes still running: 1

### 3: explicit rule in /etc/qubes/policy.d/30-test-udp.policy: qubes.ConnectUDP +53 test-uc test-us allow  [2026-12-12T18:20:30Z]
940 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
forwarder processes still running: 1

### 3b: same rule, 200 queries in a row (integrity)  [2026-12-12T18:20:33Z]
answered with matching id: 200/200

### 3c: other port not allowed by the explicit rule (+5353)  [2026-12-12T18:20:36Z]
DNS example.org -> no answer (timeout)
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 4: WireGuard skipped (wg tool or module missing in the template)  [2026-12-12T18:20:43Z]

### 5: regression: qvm-connect-tcp still works (qubes.ConnectTCP +2222)  [2026-12-12T18:20:43Z]
tcp-ok

### end stock-dom0  [2026-12-12T18:20:46Z]
```

Full log: [before-stock-dom0.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/96ebb97936247408b6c9b046cd33b8de439a3790/proofs/QubesOS__qubes-core-admin__997/logs/before-stock-dom0.txt)

</details>

<details><summary>After: 90-default.policy from this PR (same steps)</summary>

```

### run pr997-dom0: template test-t703  [2026-12-12T18:35:53Z]
qubes-core-dom0-4.3.53-1.pr997.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
24:# WARNING: Like qubes.ConnectTCP, qubes.ConnectUDP exposes a port on the
27:# Example of policy: qubes.ConnectUDP +53 work @default allow target=resolver
28:qubes.ConnectUDP        *           @anyvm          @anyvm      deny
29:qubes.ConnectUDP        *           @anyvm          dom0        deny
qubes-core-agent-4.3.48-1.pr703.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.pr703.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
lrwxrwxrwx. 1 root root     34 Dec 12 10:05 /etc/qubes-rpc/qubes.ConnectUDP -> /usr/lib/qubes/connect-udp-service
-rwxr-xr-x. 1 root root 704184 Dec 12 10:05 /usr/bin/qvm-connect-udp
64d61d8d92776e892ec8fdae8355faf612ad50c10df129091181b56e07cf0271  /usr/bin/qvm-connect-udp
2100f93799b0caef331619c4a1ba0407220cd5140eac1acf3118e79e88cc5d7c  /usr/lib/qubes/connect-udp-service
(client has no NetVM)
UNCONN 0      0          127.0.0.1:53        0.0.0.0:*   
ok

### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T18:35:54Z]
1700 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 2: late wildcard rule in /etc/qubes/policy.d/95-test-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T18:36:07Z]
1776 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 3: explicit rule in /etc/qubes/policy.d/30-test-udp.policy: qubes.ConnectUDP +53 test-uc test-us allow  [2026-12-12T18:36:19Z]
1852 qvm-connect-udp 1053:test-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to test-us:53
forwarder processes still running: 1

### 3b: same rule, 200 queries in a row (integrity)  [2026-12-12T18:36:22Z]
answered with matching id: 200/200

### 3c: other port not allowed by the explicit rule (+5353)  [2026-12-12T18:36:25Z]
DNS example.org -> no answer (timeout)
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused

### 4: WireGuard skipped (wg tool or module missing in the template)  [2026-12-12T18:36:32Z]

### 5: regression: qvm-connect-tcp still works (qubes.ConnectTCP +2222)  [2026-12-12T18:36:32Z]
tcp-ok

### end pr997-dom0  [2026-12-12T18:36:35Z]
```

Full log: [after-pr997-dom0.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/96ebb97936247408b6c9b046cd33b8de439a3790/proofs/QubesOS__qubes-core-admin__997/logs/after-pr997-dom0.txt)

</details>

Related to QubesOS/qubes-issues#11335

Written with AI assistance.
