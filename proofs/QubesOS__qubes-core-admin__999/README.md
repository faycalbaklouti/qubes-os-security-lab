# QubesOS/qubes-core-admin#999: expiring firewall rules after a qubesd restart (live test)

**Result: the PR fixes the bug in a live Qubes OS 4.3.2 dom0.** With the stock package, a temporary
`expire=` rule stayed active in the NetVM after `qubesd` restarted, long after it expired, while
`qvm-firewall list` no longer showed it. With the PR, the expired rule was gone from the NetVM's QubesDB
and its traffic was dropped.

| Check (rules: `accept proto=icmp expire=+75`, then `drop`; `qubesd` restarted before expiry) | Stock 4.3.53 | With #999 |
|---|---|---|
| `qvm-firewall list` after expiry | `drop` only | `drop` only |
| NetVM QubesDB `/qubes-firewall/<ip>/` after expiry | `0000 = action=accept proto=icmp`, `0001 = action=drop` | `0000 = action=drop` |
| ping from the qube after expiry (3 sent) | 3 received, 3 echo requests left the NetVM | 0 received, 0 left |
| Regression: non-expiring rules, reset, qube restart | works | works |

## What was tested
- PR head tested: `cbb0d31331fbda6254abc3334a99444c07b8b0e8` (as a release4.3 backport, commit `c472e39a8f62749564e7f18d665ee3d83f82fc17`, see `backport-equivalence.txt`).
  The PR targets `main` (4.4); the lab runs Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53). The PR commit was
  cherry-picked onto `v4.3.53` (two adjacent-context conflicts in `qubes/firewall.py` and `qubes/vm/mix/net.py`,
  resolved by keeping both sides). Every added/removed line in `qubes/firewall.py`, `qubes/vm/mix/net.py`,
  `qubes/app.py` and the tests is identical to the PR head (`backport-equivalence.txt`).
- Built as `qubes-core-dom0-4.3.53-1.l4pr999.fc41.noarch.rpm` (Fedora 41 container, `rpmbuild -bb --nocheck`
  from the repo spec), installed with `rpm -Uvh`, `qubesd` restarted; stock `qubes-core-dom0-4.3.53-1.fc41`
  (signed, from yum.qubes-os.org) for the "before" run and restored afterwards (`logs/package-swaps.txt`).
- Environment: nested Qubes OS 4.3.2 lab on AWS (KVM, KSM on in the host; not relevant for this functional
  test), Xen 4.19.6, dom0 kernel 6.18.64-1, `qubes-core-admin-client` 4.3.36, dom0 boot_id `7f0f933a`.
  Throwaway qubes: `e2e-l4-up` (upstream, provides network), `e2e-l4-fws` (NetVM running `qubes-firewall`,
  stock `qubes-core-agent-networking` 4.3.48), `e2e-l4-c9` (the client).
- Script: `logs/sadmin.sh` case `999`, driver `logs/runadmin.sh` (stock run, PR run, restore).

## Not covered
- The disposable part of the script (template with an expiring rule, named disposable cloned from it) was
  inconclusive in both runs: the nested lab took longer to start the disposable than the 75 s expiry, so the
  rule had already expired before the first probe. The `Firewall.clone()` timer path is covered by the PR's
  unit tests only.
- `main` itself was not run (it needs a 4.4 dom0).
