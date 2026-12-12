<details><summary>Before: stock qubes-core-dom0 4.3.53</summary>

```
### run stock-pr1011 case 1011  [2026-12-12T15:06:03Z]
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

### A e2e-l4-a11: manually set IP 10.137.0.250, single rule drop, running  [2026-12-12T15:06:48Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-a11 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### qvm-clone e2e-l4-a11 -> e2e-l4-b11 (copies the manually set IP), set e2e-l4-b11 firewall to accept  [2026-12-12T15:06:51Z]
clone rc=0
    e2e-l4-b11 ip: 10.137.0.250
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start e2e-l4-b11 while e2e-l4-a11 is running  [2026-12-12T15:06:55Z]
start rc=0
e2e-l4-a11|Running|10.137.0.250
e2e-l4-b11|Running|10.137.0.250

### is e2e-l4-a11 still firewalled?  [2026-12-12T15:07:39Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE e2e-l4-a11 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 3

### regression: halt e2e-l4-a11, then e2e-l4-b11 starts and has accept  [2026-12-12T15:07:45Z]
start rc=0
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE e2e-l4-b11 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### regression: normal qube clone+start (auto IP)  [2026-12-12T15:08:41Z]
both started
e2e-l4-c11|Running|10.137.0.40
e2e-l4-c11b|Running|10.137.0.41
Traceback (most recent call last):
Traceback (most recent call last):
(qubesd journal tracebacks end)

### end stock-pr1011 1011  [2026-12-12T15:10:40Z]
```

Full log: `logs/before-stock.txt`
</details>

<details><summary>After: qubes-core-dom0 4.3.53 + #1011</summary>

```
### run pr1011 case 1011  [2026-12-12T15:10:48Z]
qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch
xen-runtime-4.19.6-7.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
xen_version            : 4.19.6
6.18.64-1.qubes.fc41.x86_64
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
80bb34680e529b1f9c1cf74b18a788ef1d2622267783a9d734866293b594313d  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
5eace54fee53b6136866b7ac258782e942640a1f3a2e7e5ed7ed768185890abf  app.py
qubes-core-agent-networking-4.3.48-1.fc44.noarch
server ip 10.137.0.23

### A e2e-l4-a11: manually set IP 10.137.0.250, single rule drop, running  [2026-12-12T15:11:32Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-a11 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### qvm-clone e2e-l4-a11 -> e2e-l4-b11 (copies the manually set IP), set e2e-l4-b11 firewall to accept  [2026-12-12T15:11:35Z]
clone rc=0
    e2e-l4-b11 ip: 10.137.0.250
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start e2e-l4-b11 while e2e-l4-a11 is running  [2026-12-12T15:11:39Z]
WARN: qvm-start e2e-l4-b11 failed (try 1)
WARN: e2e-l4-b11 qrexec not answering
start rc=1
e2e-l4-a11|Running|10.137.0.250
e2e-l4-b11|Halted|10.137.0.250

### is e2e-l4-a11 still firewalled?  [2026-12-12T15:32:51Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-a11 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0

### regression: halt e2e-l4-a11, then e2e-l4-b11 starts and has accept  [2026-12-12T15:33:03Z]
start rc=0
    QubesDB in e2e-l4-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE e2e-l4-b11 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3

### regression: normal qube clone+start (auto IP)  [2026-12-12T15:34:30Z]
both started
e2e-l4-c11|Running|10.137.0.40
e2e-l4-c11b|Running|10.137.0.41
(qubesd journal tracebacks end)

### end pr1011 1011  [2026-12-12T15:41:22Z]
```

Full log: `logs/after-pr1011.txt`
</details>

<details><summary>qubesd journal: start of the clone refused (with #1011)</summary>

```
2026-12-12T15:11:35+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Creating directory: /var/lib/qubes/appvms/e2e-l4-b11
2026-12-12T15:11:36+00:00 dom0 qubesd[104230]: INFO: Updating appmenus for 'e2e-l4-b11' in 'dom0'
2026-12-12T15:11:36+00:00 dom0 qubesd[104230]: INFO: Updating appmenus for 'e2e-l4-b11' in 'dom0'
2026-12-12T15:11:37+00:00 dom0 qubesd[104230]: INFO: Updating appmenus for 'e2e-l4-b11' in 'dom0'
2026-12-12T15:11:39+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
2026-12-12T15:11:40+00:00 dom0 qubesd[104230]: WARNING: vm.e2e-l4-b11: Address 10.137.0.250 is already used by running qube e2e-l4-a11 on e2e-l4-fws
2026-12-12T15:11:40+00:00 dom0 qubesd[104230]: ERROR: vm.e2e-l4-b11: Start failed: Cannot start qube e2e-l4-b11: address 10.137.0.250 is already used by another running qube on e2e-l4-fws
2026-12-12T15:12:02+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
2026-12-12T15:12:03+00:00 dom0 qubesd[104230]: WARNING: vm.e2e-l4-b11: Address 10.137.0.250 is already used by running qube e2e-l4-a11 on e2e-l4-fws
2026-12-12T15:12:03+00:00 dom0 qubesd[104230]: ERROR: vm.e2e-l4-b11: Start failed: Cannot start qube e2e-l4-b11: address 10.137.0.250 is already used by another running qube on e2e-l4-fws
2026-12-12T15:12:25+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
2026-12-12T15:12:26+00:00 dom0 qubesd[104230]: WARNING: vm.e2e-l4-b11: Address 10.137.0.250 is already used by running qube e2e-l4-a11 on e2e-l4-fws
2026-12-12T15:12:26+00:00 dom0 qubesd[104230]: ERROR: vm.e2e-l4-b11: Start failed: Cannot start qube e2e-l4-b11: address 10.137.0.250 is already used by another running qube on e2e-l4-fws
2026-12-12T15:12:48+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
2026-12-12T15:12:49+00:00 dom0 qubesd[104230]: WARNING: vm.e2e-l4-b11: Address 10.137.0.250 is already used by running qube e2e-l4-a11 on e2e-l4-fws
2026-12-12T15:12:49+00:00 dom0 qubesd[104230]: ERROR: vm.e2e-l4-b11: Start failed: Cannot start qube e2e-l4-b11: address 10.137.0.250 is already used by another running qube on e2e-l4-fws
2026-12-12T15:12:55+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
2026-12-12T15:12:56+00:00 dom0 qubesd[104230]: WARNING: vm.e2e-l4-b11: Address 10.137.0.250 is already used by running qube e2e-l4-a11 on e2e-l4-fws
2026-12-12T15:12:56+00:00 dom0 qubesd[104230]: ERROR: vm.e2e-l4-b11: Start failed: Cannot start qube e2e-l4-b11: address 10.137.0.250 is already used by another running qube on e2e-l4-fws
2026-12-12T15:13:03+00:00 dom0 qubesd[104230]: INFO: vm.e2e-l4-b11: Starting qube e2e-l4-b11
```

Full log: `logs/qubesd-journal-pr1011-refusal.txt`
</details>

<details><summary>Package swaps (stock -> PR -> stock restored, file hashes)</summary>

```
=== runadmin pr1011 case 1011 2026-12-12T15:05:54Z
[swap] 2026-12-12T15:05:54Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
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

[swap] 2026-12-12T15:10:40Z before: qubes-core-dom0-4.3.53-1.fc41.noarch
rpms/rpm-admin-pr1011/qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch.rpm: digests OK
Updating / installing...
Cleaning up / removing...
[swap] after: qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch  qubesd: active
f66106528523ce9bda09f9bb30fceb8c4a204209b1773f66b44ffaeb448287f3  firewall.py
80bb34680e529b1f9c1cf74b18a788ef1d2622267783a9d734866293b594313d  vm/mix/net.py
1d04c19e0394866e4eb64d0c540cb64b1303a87ae1c486c674f784eca4d3857a  vm/dispvm.py
e4ff148f315f4ed8257c2a2964264ecefec6ab80b7a6b1e2df368856b17ff811  vm/mix/dvmtemplate.py
5eace54fee53b6136866b7ac258782e942640a1f3a2e7e5ed7ed768185890abf  app.py
1fd6ff5b2baa904a08aa837a6aedb704d6cf32261f8ab42389c8ebb93f3aaf43  /etc/qubes/policy.d/90-default.policy
.M.......    /var/run/qubes
[rpm -V end]
369afb61b4fc96ace77a0f213d6ec84bee0448b9

=== restore stock
[swap] 2026-12-12T15:41:22Z before: qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch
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
=== runadmin done 2026-12-12T15:41:45Z
```

Full log: `logs/package-swaps.txt`
</details>

<details><summary>Unit tests / CI</summary>

GitLab CI for head a64b06fa: https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3182392023 (success).
</details>
