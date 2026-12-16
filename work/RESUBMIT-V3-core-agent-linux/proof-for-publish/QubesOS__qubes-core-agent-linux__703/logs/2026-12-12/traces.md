<details><summary>Stock template: no qvm-connect-udp</summary>

```
qubes-core-agent-4.3.48-1.fc44.x86_64
ls: cannot access '/usr/bin/qvm-connect-udp': No such file or directory
ls: cannot access '/etc/qubes-rpc/qubes.ConnectUDP': No such file or directory
```

Full log: `logs/before-stock-template.txt`
</details>

<details><summary>With #703 (stock dom0 policy): DNS forwarding, refusals, regression</summary>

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

Full log: `logs/run-stock-dom0.txt`
</details>

<details><summary>With #703: WireGuard through qvm-connect-udp</summary>

```
### run wg-stockdom0: template e2e-l4-t703  [2026-12-12T19:43:13Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
xen_version            : 4.19.6
17:# WARNING: The qubes.ConnectTCP service is dangerous and allows any
21:# Example of policy: qubes.ConnectTCP +22 mytcp-client @default allow target=mytcp-server
22:qubes.ConnectTCP        *           @anyvm          @anyvm      deny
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
### 1: no policy rule for qubes.ConnectUDP (default)  [2026-12-12T19:43:15Z]
1828 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> no answer (timeout)
DNS example.org -> no answer (timeout)
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
forwarder processes still running: 0
### 2: late wildcard rule in /etc/qubes/policy.d/95-e2e-l4-wildcard.policy: qubes.ConnectUDP * @anyvm @anyvm allow  [2026-12-12T19:43:28Z]
1905 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
forwarder processes still running: 1
### 3: explicit rule in /etc/qubes/policy.d/30-e2e-l4-udp.policy: qubes.ConnectUDP +53 e2e-l4-uc e2e-l4-us allow  [2026-12-12T19:43:31Z]
1981 qvm-connect-udp 1053:e2e-l4-us:53
DNS www.qubes-os.org -> id ok answers 1 A 192.0.2.80
DNS example.org -> id ok answers 1 A 192.0.2.80
[forwarder log]
Forwarding UDP 127.0.0.1:1053 to e2e-l4-us:53
forwarder processes still running: 1
### 3b: same rule, 200 queries in a row (integrity)  [2026-12-12T19:43:33Z]
answered with matching id: 200/200
### 3c: other port not allowed by the explicit rule (+5353)  [2026-12-12T19:43:36Z]
DNS example.org -> no answer (timeout)
Request refused
qvm-connect-udp: qubes.ConnectUDP+5353 was refused
### 4: WireGuard tunnel through qvm-connect-udp (+51820)  [2026-12-12T19:43:44Z]
5 packets transmitted, 5 received, 0% packet loss, time 2005ms
  latest handshake: 4 seconds ago
  transfer: 732 B received, 820 B sent
### 5: regression: qvm-connect-tcp still works (qubes.ConnectTCP +2222)  [2026-12-12T19:43:51Z]
tcp-ok
### end wg-stockdom0  [2026-12-12T19:43:54Z]
```

Full log: `logs/run-wireguard.txt`
</details>

<details><summary>With #703 and the #997 policy: late wildcard refused</summary>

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

Full log: `logs/run-with-997-dom0.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head 47c7d183: https://gitlab.com/QubesOS/qubes-core-agent-linux/-/pipelines/3178419802 (success).
</details>
