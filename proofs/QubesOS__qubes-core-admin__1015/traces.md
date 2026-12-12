<details><summary>Before: stock qubes-core-dom0 4.3.53</summary>

```
### run stock-pr1015 case 1015  [2026-12-12T15:00:05Z]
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

### waiting for one preloaded disposable of e2e-l4-d15  [2026-12-12T15:00:08Z]
    preloaded: disp9235
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### change the disposable template: firewall drop + tag l4tag  [2026-12-12T15:00:34Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    preloaded now: disp9235 (was disp9235)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### use the preloaded disposable: qvm-run --dispvm=e2e-l4-d15 ping  [2026-12-12T15:01:05Z]
    running in disp9235 3 received 
    echo requests leaving e2e-l4-fws: 3

### regression: preload refills after use  [2026-12-12T15:01:15Z]
    preloaded: disp8431
(qubesd journal tracebacks end)

### end stock-pr1015 1015  [2026-12-12T15:02:33Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-dom0 4.3.53 + #1015</summary>

```
### run pr1015 case 1015  [2026-12-12T15:02:41Z]
qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
3b4aecc2e277b20e4ff153d02b61511ae3621285a35fe94119319cf2c4be33a4  vm/dispvm.py
828d07b3deaafd7cfbee28ca2962014c45cd03d10fc9d6b951fa2f01b6f46ac7  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### waiting for one preloaded disposable of e2e-l4-d15  [2026-12-12T15:02:44Z]
    preloaded: disp409
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### change the disposable template: firewall drop + tag l4tag  [2026-12-12T15:03:10Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    preloaded now: disp4834 (was disp409)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0
l4tag

### use the preloaded disposable: qvm-run --dispvm=e2e-l4-d15 ping  [2026-12-12T15:03:48Z]
    running in disp4834 0 received 
    echo requests leaving e2e-l4-fws: 0

### regression: preload refills after use  [2026-12-12T15:04:29Z]
    preloaded: disp6661
Traceback (most recent call last):
Traceback (most recent call last):
(qubesd journal tracebacks end)

### end pr1015 1015  [2026-12-12T15:05:47Z]
```

Full log: `logs/after-pr1015.txt`
</details>

<details><summary>Package swaps (stock -> PR -> stock restored, file hashes)</summary>

```
=== runadmin pr1015 case 1015 2026-12-12T14:59:55Z
[swap] 2026-12-12T14:59:55Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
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

[swap] 2026-12-12T15:02:33Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr1015/qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  vm/mix/net.py
3b4aecc2e277b20e4ff153d02b61511ae3621285a35fe94119319cf2c4be33a4  vm/dispvm.py
828d07b3deaafd7cfbee28ca2962014c45cd03d10fc9d6b951fa2f01b6f46ac7  vm/mix/dvmtemplate.py
bb20fce4b1adfb0b226a775c93276315dddca21534f53fd35485dfc3b064b4f6  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
9e46df8bf5cf4c3d3f89093b417f6ed48ea73803

=== restore stock
[swap] 2026-12-12T15:05:47Z before: qubes-core-dom0-4.3.53-1.l4pr1015.fc41.noarch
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
=== runadmin done 2026-12-12T15:05:54Z
```

Full log: `logs/package-swaps.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head cf724bf8: https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187755801 (success).
</details>
