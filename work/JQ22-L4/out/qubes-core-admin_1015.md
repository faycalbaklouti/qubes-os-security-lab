Updating a disposable template's firewall rules or tags does not mark already-preloaded disposables outdated, so the next `qvm-run --dispvm` hands out a preloaded qube running stale firewall rules or old tags.

Compare firewall rules and non-system tags in `is_preload_outdated()` and refresh waiting preloads on template firewall or tag changes. Without #1000, a waiting preload whose template has custom firewall rules will also be replaced after a `qubesd` restart.

### Tested

Unit tests in Fedora 45: the new firewall, tag, and refresh tests fail on `main` and pass with the fix (`pylint 4.2` `10.00/10`, `black -l80`, `mypy`, `0` merge conflicts with #989, #999, #1000, #1010, #1011). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187755801).

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (runtime changes identical, see [backport-equivalence.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/backport-equivalence.txt)) and installed as a `qubes-core-dom0` RPM. With `preload-dispvm-max=1` and one preload waiting, the disposable template got a `drop` rule and a new tag.

| | Stock 4.3.53 | With this PR |
|---|---|---|
| Preload after the template change | same qube, still `accept` and old tags | replaced, `drop` and the new tag |
| Pings from `qvm-run --dispvm` | 3/3 left the NetVM | 0 |
| Preload refilled after use | yes | yes |

```
# stock 4.3.53
    preloaded now: disp9235 (was disp9235)
    running in disp9235 3 received
# with this PR
    preloaded now: disp4834 (was disp409)
    running in disp4834 0 received
```

One side effect showed up with this PR. The old preload (`disp409`) was still starting when it was discarded, its start then failed, and `qubesd` logged an unhandled exception from the task that was filling the preload:

```
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: ERROR: vm.disp409: Start failed: Cannot connect to qrexec agent for 1800 seconds, see /var/log/xen/console/guest-disp409.log for details
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: ERROR: Task exception was never retrieved
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: future: <Task finished name='Task-691' coro=<Emitter.fire_event_async() done, defined at /usr/lib/python3.13/site-packages/qubes/events.py:212> exception=QubesVMError('Cannot connect to qrexec agent for 1800 seconds, see /var/log/xen/console/guest-disp409.log for details')>
```

The traceback goes through `on_domain_preload_dispvm_used()` and `DispVM.start()` ([full journal](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/logs/qubesd-journal-pr1015-run.txt)). The replacement preload worked normally. I haven't checked whether discarding a still-starting preload logs the same on `main` through another path, so this may need a guard here.

Full logs and the package swap record: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/README.md). Qube names in the traces are shortened to `test-*`.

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

### waiting for one preloaded disposable of test-d15  [2026-12-12T15:00:08Z]
    preloaded: disp9235
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### change the disposable template: firewall drop + tag newtag  [2026-12-12T15:00:34Z]
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
1   accept  -     -         -        -               -          -       -
    preloaded now: disp9235 (was disp9235)
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### use the preloaded disposable: qvm-run --dispvm=test-d15 ping  [2026-12-12T15:01:05Z]
    running in disp9235 3 received 
    echo requests leaving test-fws: 3

### regression: preload refills after use  [2026-12-12T15:01:15Z]
    preloaded: disp8431
(qubesd journal tracebacks end)

### end stock-pr1015 1015  [2026-12-12T15:02:33Z]
```

Full log: [before-stock.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/logs/before-stock.txt)

</details>

<details><summary>After: qubes-core-dom0 4.3.53 with this PR (same steps)</summary>

```
### run pr1015 case 1015  [2026-12-12T15:02:41Z]
qubes-core-dom0-4.3.53-1.pr1015.fc41.noarch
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

### waiting for one preloaded disposable of test-d15  [2026-12-12T15:02:44Z]
    preloaded: disp409
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
audiovm-dom0
created-by-dom0
guivm-dom0

### change the disposable template: firewall drop + tag newtag  [2026-12-12T15:03:10Z]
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
newtag

### use the preloaded disposable: qvm-run --dispvm=test-d15 ping  [2026-12-12T15:03:48Z]
    running in disp4834 0 received 
    echo requests leaving test-fws: 0

### regression: preload refills after use  [2026-12-12T15:04:29Z]
    preloaded: disp6661
Traceback (most recent call last):
Traceback (most recent call last):
(qubesd journal tracebacks end)

### end pr1015 1015  [2026-12-12T15:05:47Z]
```

Full log: [after-pr1015.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/746360e143b384d4eac136cd1883124e0c865d82/proofs/QubesOS__qubes-core-admin__1015/logs/after-pr1015.txt)

</details>

Fixes QubesOS/qubes-issues#11372

Written with AI assistance.
