<details><summary>Before: stock qubes-core-dom0 4.3.53 (expiring rule, qubesd restart, probe after expiry; regression at the end)</summary>

```
### run stock-pr999 case 999  [2026-12-12T13:42:16Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### A: running qube, rules: accept icmp expire=+75 s, then drop  [2026-12-12T13:45:44Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +59s    -
1   drop    -     -         -        -               -          -       -
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### restart qubesd  [2026-12-12T13:46:38Z]
active

### B: disposable template with accept icmp expire=+75 s, then drop; named disposable created from it  [2026-12-12T13:46:46Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    PROBE e2e-l4-n9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### A after expiry (761 s after the rule was added, qubesd restarted in between)  [2026-12-12T13:58:41Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.35/:
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### B after expiry (730 s after the template rule was added)  [2026-12-12T13:58:58Z]
  template:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disposable:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.28.28/:
      0001 = action=drop
      policy = drop
    PROBE e2e-l4-n9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### regression: non-expiring rules, list/reset, start/stop  [2026-12-12T13:59:19Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     icmp      -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    PROBE e2e-l4-c9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3
qvm-shutdown: error: Failed to shut down: e2e-l4-c9
Error: domain e2e-l4-c9 is already running
WARN: qvm-start e2e-l4-c9 failed (try 1)
restart of e2e-l4-c9 ok
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3
(qubesd journal errors end)

### end stock-pr999 999  [2026-12-12T14:16:58Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-dom0 4.3.53 + #999 (same steps)</summary>

```
### run pr999 case 999  [2026-12-12T14:17:15Z]
qubes-core-dom0-4.3.53-1.l4pr999.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
abd042ee197f7ecac25c5dcb88c6bc10987a11c765556b69f46d30f72874b6f2  firewall.py
22f57915d99b27bf9bceb3cd34e12da0e9374736630fa0eedec05954e88b32ac  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
ccf54b54055ff0b5313fc90fcd22024e0edc8be34711b7f806f772fdba6049eb  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### A: running qube, rules: accept icmp expire=+75 s, then drop  [2026-12-12T14:18:32Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     icmp      -        -               -          +73s    -
1   drop    -     -         -        -               -          -       -
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### restart qubesd  [2026-12-12T14:18:43Z]
active

### B: disposable template with accept icmp expire=+75 s, then drop; named disposable created from it  [2026-12-12T14:19:10Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    PROBE e2e-l4-n9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### A after expiry (149 s after the rule was added, qubesd restarted in between)  [2026-12-12T14:21:02Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.29/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-c9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### B after expiry (115 s after the template rule was added)  [2026-12-12T14:21:08Z]
  template:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disposable:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.31.156/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-n9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### regression: non-expiring rules, list/reset, start/stop  [2026-12-12T14:21:14Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     icmp      -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    PROBE e2e-l4-c9 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3
restart of e2e-l4-c9 ok
    PROBE e2e-l4-c9 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3
ERROR: Task was destroyed but it is pending!
ERROR: Task was destroyed but it is pending!
(qubesd journal errors end)

### end pr999 999  [2026-12-12T14:33:09Z]
```

Full log: `logs/after-pr999.txt`
</details>

<details><summary>Package swaps (stock -> PR -> stock restored, file hashes)</summary>

```
=== runadmin pr999 case 999 2026-12-12T13:41:05Z
[swap] 2026-12-12T13:41:05Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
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

[swap] 2026-12-12T14:16:58Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr999/qubes-core-dom0-4.3.53-1.l4pr999.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr999.fc41.noarch  qubesd: active
abd042ee197f7ecac25c5dcb88c6bc10987a11c765556b69f46d30f72874b6f2  firewall.py
22f57915d99b27bf9bceb3cd34e12da0e9374736630fa0eedec05954e88b32ac  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
ccf54b54055ff0b5313fc90fcd22024e0edc8be34711b7f806f772fdba6049eb  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
c472e39a8f62749564e7f18d665ee3d83f82fc17

### end pr999 999  [2026-12-12T14:33:09Z]
=== restore stock
[swap] 2026-12-12T14:33:09Z before: qubes-core-dom0-4.3.53-1.l4pr999.fc41.noarch
rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm: digests signatures OK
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
=== runadmin done 2026-12-12T14:37:28Z
```

Full log: `logs/package-swaps.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head cbb0d313: https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187591196 (success). The PR unit tests in qubes/tests/firewall.py ran there.
</details>
