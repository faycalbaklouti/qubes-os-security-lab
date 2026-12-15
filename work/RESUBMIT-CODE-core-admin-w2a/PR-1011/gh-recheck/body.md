Prevent two running qubes on the same NetVM from sharing an IP address and overwriting each other's `/qubes-firewall/<ip>/` rules in QubesDB, while keeping `qvm-clone` working on qubes with a manually set IP.

`qvm-clone` creates the destination qube halted and copies `ip` via the Admin API. Rejecting duplicate IPs on halted qubes breaks `qvm-clone`, while letting two qubes share an IP on the same NetVM lets the second replace the first's firewall rules in `sys-firewall`.

Halted qubes may still share an address, while at most one non-halted qube per address may use a given NetVM:

- `on_pre_spawn()` and `attach_network()` refuse to connect when another non-halted qube holds the IPv4/IPv6 address on that NetVM. Active qubes track their live interface address until detach or shutdown (recovered from libvirt XML on `domain-load`) so online `ip` edits keep protecting the live interface.
- Changing `ip`, `ip6`, `netvm`, or `default_netvm` on a non-halted qube fails on collision (checking auto IPv6 only when enabled on the target NetVM, without leaking qube names in Admin API errors).
- `reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()` skip halted duplicates when a running qube owns the address; pre-existing running duplicates fail closed to `drop` until one halts.
- `ip`/`ip6` use `clone=False` so disposables do not inherit manually set IPs, and new `qid`/`dispid` allocation avoids existing manually set addresses when free IDs exist.

### Tested

Unit tests: 15 new tests in `qubes/tests/vm/mix/net.py` fail on `main` and pass here (and on a `release4.3` backport; 100% diff coverage, `black -l 80`, 0 `pylint` 4.2 messages in touched files, conflict-free with #999/#1000/#1008/#1009/#1010). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3182392023).

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (runtime changes identical, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/backport-equivalence.txt)) and installed as a `qubes-core-dom0` RPM. A running qube with the manually set IP `10.137.0.250` and the single rule `drop` was cloned with `qvm-clone`, and the clone's firewall was set to `accept`.

| | Stock 4.3.53 | With this PR |
|---|---|---|
| Start the clone while the original runs | starts | refused |
| NetVM rules for `10.137.0.250` | `accept` (the clone's) | `drop` (the original's) |
| Original qube's pings leaving the NetVM | 3 | 0 |
| Clone started after the original halts | starts with `accept` | starts with `accept` |
| Clone + start of qubes with automatic IPs | works | works |

```
# stock 4.3.53, both qubes running with 10.137.0.250
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 3
# with this PR, qubesd journal
2026-12-12T15:11:40+00:00 dom0 qubesd[104230]: ERROR: vm.test-b11: Start failed: Cannot start qube test-b11: address 10.137.0.250 is already used by another running qube on test-fws
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
```

The test harness retried the refused start several times, so the journal has the same refusal more than once ([journal excerpt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/logs/qubesd-journal-pr1011-refusal.txt)). Full logs and the package swap record: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/README.md). Qube names in the traces are shortened to `test-*`.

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

### A test-a11: manually set IP 10.137.0.250, single rule drop, running  [2026-12-12T15:06:48Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### qvm-clone test-a11 -> test-b11 (copies the manually set IP), set test-b11 firewall to accept  [2026-12-12T15:06:51Z]
clone rc=0
    test-b11 ip: 10.137.0.250
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start test-b11 while test-a11 is running  [2026-12-12T15:06:55Z]
start rc=0
test-a11|Running|10.137.0.250
test-b11|Running|10.137.0.250

### is test-a11 still firewalled?  [2026-12-12T15:07:39Z]
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 3

### regression: halt test-a11, then test-b11 starts and has accept  [2026-12-12T15:07:45Z]
start rc=0
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE test-b11 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3

### regression: normal qube clone+start (auto IP)  [2026-12-12T15:08:41Z]
both started
test-c11|Running|10.137.0.40
test-c11b|Running|10.137.0.41
Traceback (most recent call last):
Traceback (most recent call last):
(qubesd journal tracebacks end)

### end stock-pr1011 1011  [2026-12-12T15:10:40Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-dom0 4.3.53 with this PR (same steps)</summary>

```
### run pr1011 case 1011  [2026-12-12T15:10:48Z]
qubes-core-dom0-4.3.53-1.pr1011.fc41.noarch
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

### A test-a11: manually set IP 10.137.0.250, single rule drop, running  [2026-12-12T15:11:32Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### qvm-clone test-a11 -> test-b11 (copies the manually set IP), set test-b11 firewall to accept  [2026-12-12T15:11:35Z]
clone rc=0
    test-b11 ip: 10.137.0.250
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start test-b11 while test-a11 is running  [2026-12-12T15:11:39Z]
WARN: qvm-start test-b11 failed (try 1)
WARN: test-b11 qrexec not answering
start rc=1
test-a11|Running|10.137.0.250
test-b11|Halted|10.137.0.250

### is test-a11 still firewalled?  [2026-12-12T15:32:51Z]
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=drop
      policy = drop
    PROBE test-a11 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### regression: halt test-a11, then test-b11 starts and has accept  [2026-12-12T15:33:03Z]
start rc=0
    QubesDB in test-fws /qubes-firewall/10.137.0.250/:
      0000 = action=accept
      policy = drop
    PROBE test-b11 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3

### regression: normal qube clone+start (auto IP)  [2026-12-12T15:34:30Z]
both started
test-c11|Running|10.137.0.40
test-c11b|Running|10.137.0.41
(qubesd journal tracebacks end)

### end pr1011 1011  [2026-12-12T15:41:22Z]
```

Full log: [after-pr1011.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3b7df6851104cfac038f3d70ed2baee8dc825422/proofs/QubesOS__qubes-core-admin__1011/logs/after-pr1011.txt)

</details>

Fixes QubesOS/qubes-issues#11365

Written with AI assistance.
