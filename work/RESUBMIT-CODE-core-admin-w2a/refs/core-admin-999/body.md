Fixes temporary `expire=` firewall rules remaining active in `sys-firewall` after `qubesd` restarts or when cloned into disposables. A temporary rule is how a user lets a firewalled qube online for a few minutes, for example with Qube Settings' "Allow full access for X min". With this bug, software in that qube keeps the access after the time is up, while `qvm-firewall` shows it as blocked. In the test below, pings from the qube still got through more than ten minutes after a 75-second rule had expired on stock 4.3.53, and none did with this PR.

Temporary rules rely on an in-memory `asyncio` timer in `qubesd` (QubesDB entries omit `expire=`). Because `Firewall.save()` was the only place scheduling expiration and `vm.firewall` is lazy-loaded, restarting `qubesd` dropped the timer and left expired allow rules enforced while `qvm-firewall` hid them.

### Change

- Have `_expire_rules()` drop expired rules from `self.rules` in a single pass and return `(expired, nearest_expire)`, used by both `save()` and the timer callback `_on_expire_timer()`.
- Schedule the nearest expiration timer in `Firewall.load()`, `Firewall.clone()`, and `Firewall.save()`, and cancel it on domain deletion, disk removal, or `close()`.
- Load `self.firewall` on `domain-load` in `NetVMMixin`, scheduling `call_later(0.0, self._on_expire_timer)` for already-expired rules so QubesDB resyncs after startup handlers finish.

### Tested

Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (changed lines identical, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7/proofs/QubesOS__qubes-core-admin__999/backport-equivalence.txt)) and installed as a `qubes-core-dom0` RPM. A running qube got `accept proto=icmp expire=+75` before a final `drop`, and `qubesd` was restarted before the rule expired.

| After the 75 s rule expired | Stock 4.3.53 (checked at 761 s) | With this PR (checked at 149 s) |
|---|---|---|
| `qvm-firewall list` | `drop` only | `drop` only |
| QubesDB rules in the NetVM | `accept proto=icmp`, `drop` | `drop` |
| Pings from the qube | 3/3 got through | 0/3 |

```
# stock 4.3.53, 761 s after adding the rule (qubesd restarted in between)
    QubesDB in test-fws /qubes-firewall/10.137.0.35/:
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
# with this PR, 149 s after adding the rule
    QubesDB in test-fws /qubes-firewall/10.137.0.29/:
      0000 = action=drop
      policy = drop
    PROBE test-c9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
```

Non-expiring rules, `qvm-firewall reset` and a qube restart behaved the same with and without the PR.

Not shown live: the disposable clone path. Step B in the traces (a named disposable of a template with an expiring rule) listed only `drop` on stock too, so it doesn't exercise the bug; that path is covered by the unit tests in `qubes/tests/firewall.py`. During the run with this PR, the `qubesd` journal also had two `Task was destroyed but it is pending!` lines that the stock run didn't have. The run includes a `qubesd` restart, and I haven't tracked down which task it was.

GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187591196). Full logs and the package swap record: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7/proofs/QubesOS__qubes-core-admin__999/README.md). Qube names in the traces are shortened to `test-*`.

<details><summary>Before: stock qubes-core-dom0 4.3.53 (expiring rule, qubesd restart, check after expiry, regression)</summary>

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
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3

### restart qubesd  [2026-12-12T13:46:38Z]
active

### B: disposable template with accept icmp expire=+75 s, then drop; named disposable created from it  [2026-12-12T13:46:46Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    PROBE test-n9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### A after expiry (761 s after the rule was added, qubesd restarted in between)  [2026-12-12T13:58:41Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.137.0.35/:
      0000 = action=accept proto=icmp
      0001 = action=drop
      policy = drop
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3

### B after expiry (730 s after the template rule was added)  [2026-12-12T13:58:58Z]
  template:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disposable:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.138.28.28/:
      0001 = action=drop
      policy = drop
    PROBE test-n9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### regression: non-expiring rules, list/reset, start/stop  [2026-12-12T13:59:19Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     icmp      -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    PROBE test-c9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
qvm-shutdown: error: Failed to shut down: test-c9
Error: domain test-c9 is already running
WARN: qvm-start test-c9 failed (try 1)
restart of test-c9 ok
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
(qubesd journal errors end)

### end stock-pr999 999  [2026-12-12T14:16:58Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7/proofs/QubesOS__qubes-core-admin__999/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-dom0 4.3.53 with this PR (same steps)</summary>

```
### run pr999 case 999  [2026-12-12T14:17:15Z]
qubes-core-dom0-4.3.53-1.pr999.fc41.noarch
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
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3

### restart qubesd  [2026-12-12T14:18:43Z]
active

### B: disposable template with accept icmp expire=+75 s, then drop; named disposable created from it  [2026-12-12T14:19:10Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    PROBE test-n9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### A after expiry (149 s after the rule was added, qubesd restarted in between)  [2026-12-12T14:21:02Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.137.0.29/:
      0000 = action=drop
      policy = drop
    PROBE test-c9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### B after expiry (115 s after the template rule was added)  [2026-12-12T14:21:08Z]
  template:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disposable:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.138.31.156/:
      0000 = action=drop
      policy = drop
    PROBE test-n9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0

### regression: non-expiring rules, list/reset, start/stop  [2026-12-12T14:21:14Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     icmp      -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    PROBE test-c9 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
restart of test-c9 ok
    PROBE test-c9 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
ERROR: Task was destroyed but it is pending!
ERROR: Task was destroyed but it is pending!
(qubesd journal errors end)

### end pr999 999  [2026-12-12T14:33:09Z]
```

Full log: [after-pr999.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ff0aa22d5a7c5e353633dd0a1e071cc5b27d59d7/proofs/QubesOS__qubes-core-admin__999/logs/after-pr999.txt)

</details>

Fixes QubesOS/qubes-issues#11319

Written with AI assistance.
