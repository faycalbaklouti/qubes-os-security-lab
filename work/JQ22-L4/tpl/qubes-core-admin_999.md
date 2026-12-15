Fixes temporary `expire=` firewall rules remaining active in `sys-firewall` after `qubesd` restarts or when cloned into disposables.

Temporary rules rely on an in-memory `asyncio` timer in `qubesd` (QubesDB entries omit `expire=`). Because `Firewall.save()` was the only place scheduling expiration and `vm.firewall` is lazy-loaded, restarting `qubesd` dropped the timer and left expired allow rules enforced while `qvm-firewall` hid them.

### Change

- Have `_expire_rules()` drop expired rules from `self.rules` in a single pass and return `(expired, nearest_expire)`, used by both `save()` and the timer callback `_on_expire_timer()`.
- Schedule the nearest expiration timer in `Firewall.load()`, `Firewall.clone()`, and `Firewall.save()`, and cancel it on domain deletion, disk removal, or `close()`.
- Load `self.firewall` on `domain-load` in `NetVMMixin`, scheduling `call_later(0.0, self._on_expire_timer)` for already-expired rules so QubesDB resyncs after startup handlers finish.

### Tested

Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (changed lines identical, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-admin__999 backport-equivalence.txt@@)) and installed as a `qubes-core-dom0` RPM. A running qube got `accept proto=icmp expire=+75` before a final `drop`, and `qubesd` was restarted before the rule expired.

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

GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187591196). Full logs and the package swap record: [proof](@@PROOF QubesOS__qubes-core-admin__999@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-admin__999 | Before: | Before: stock qubes-core-dom0 4.3.53 (expiring rule, qubesd restart, check after expiry, regression)@@

@@FOLD QubesOS__qubes-core-admin__999 | After: | After: qubes-core-dom0 4.3.53 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11319

Written with AI assistance.
