<details><summary>Before: stock qubes-core-dom0 4.3.53 policy (steps 1-5)</summary>

```

### run stock-dom0: template e2e-l4-t703  [2026-12-12T18:19:58Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
Error setting property netvm (but VM created): Can't set netvm to non-existing qube sys-firewall
qubes-core-agent-4.3.48-1.l4pr703.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.l4pr703.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
lrwxrwxrwx. 1 root root     34 Dec 12 10:05 /etc/qubes-rpc/qubes.ConnectUDP -> /usr/lib/qubes/connect-udp-service
-rwxr-xr-x. 1 root root 704184 Dec 12 10:05 /usr/bin/qvm-connect-udp
64d61d8d92776e892ec8fdae8355faf612ad50c10df129091181b56e07cf0271  /usr/bin/qvm-connect-udp
2100f93799b0caef331619c4a1ba0407220cd5140eac1acf3118e79e88cc5d7c  /usr/lib/qubes/connect-udp-service
(client has no NetVM)
UNCONN 0      0          127.0.0.1:53        0.0.0.0:*   
ok

### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T18:20:15Z]
783 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 2: late wildcard rule in /etc/qubes/policy.d/95-e2e-l4-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T18:20:28Z]
864 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
forwarder processes still running: 1

### 3: explicit rule in /etc/qubes/policy.d/30-e2e-l4-udp.policy: qubes.ConnectUDP +53 e2e-l4-uc e2e-l4-us allow  [2026-12-12T18:20:30Z]
940 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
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

Full log: `logs/before-stock-dom0.txt`
</details>

<details><summary>After: 90-default.policy from #997 (same steps)</summary>

```

### run pr997-dom0: template e2e-l4-t703  [2026-12-12T18:35:53Z]
qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
24:# WARNING: Like qubes.ConnectTCP, qubes.ConnectUDP exposes a port on the
27:# Example of policy: qubes.ConnectUDP +53 work @default allow target=resolver
28:qubes.ConnectUDP        *           @anyvm          @anyvm      deny
29:qubes.ConnectUDP        *           @anyvm          dom0        deny
qubes-core-agent-4.3.48-1.l4pr703.fc44.x86_64
qubes-core-agent-networking-4.3.48-1.l4pr703.fc44.noarch
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
lrwxrwxrwx. 1 root root     34 Dec 12 10:05 /etc/qubes-rpc/qubes.ConnectUDP -> /usr/lib/qubes/connect-udp-service
-rwxr-xr-x. 1 root root 704184 Dec 12 10:05 /usr/bin/qvm-connect-udp
64d61d8d92776e892ec8fdae8355faf612ad50c10df129091181b56e07cf0271  /usr/bin/qvm-connect-udp
2100f93799b0caef331619c4a1ba0407220cd5140eac1acf3118e79e88cc5d7c  /usr/lib/qubes/connect-udp-service
(client has no NetVM)
UNCONN 0      0          127.0.0.1:53        0.0.0.0:*   
ok

### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T18:35:54Z]
1700 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 2: late wildcard rule in /etc/qubes/policy.d/95-e2e-l4-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T18:36:07Z]
1776 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0

### 3: explicit rule in /etc/qubes/policy.d/30-e2e-l4-udp.policy: qubes.ConnectUDP +53 e2e-l4-uc e2e-l4-us allow  [2026-12-12T18:36:19Z]
1852 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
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

Full log: `logs/after-pr997-dom0.txt`
</details>

<details><summary>Package swaps (stock -> PR -> stock restored, file hashes)</summary>

```
[swap] 2026-12-12T18:20:46Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr997/qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch.rpm: digests OK
WARN: other lanes kept creating/starting qubes for 15 min; restarting qubesd anyway
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
f66dae99300bc8d7b80eeb898e5b7420b5416bb1ccd8d505d679c4412f87243b  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
[swap] 2026-12-12T18:36:35Z before: qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
WARN: other lanes kept creating/starting qubes for 15 min; restarting qubesd anyway
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
```

Full log: `logs/package-swaps.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 6a5c0d0a: https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3155692390 (success).
</details>
