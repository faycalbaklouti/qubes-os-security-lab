Fixes disposables created from a firewalled template losing their inherited firewall rules after a `qubesd` restart, reboot, or backup restore.

`DispVM.__init__()` clones `template.firewall` before the disposable's directory exists on disk, and nothing wrote `firewall.xml` once the directory was created.

### Change

- On `domain-create-on-disk`, save `self.firewall` when the template has a `firewall.xml` on disk (matching `AppVM` behavior and avoiding creating `firewall.xml` for default unfirewalled disposables).
- Disjoint from #999 so both PRs merge without conflict.

### Tested

Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (`qubes/vm/dispvm.py` change identical, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-admin__1000 backport-equivalence.txt@@)) and installed as a `qubes-core-dom0` RPM. The disposable template had the single rule `drop`.

| | Stock 4.3.53 | With this PR |
|---|---|---|
| `firewall.xml` of a named disposable and of an unnamed `dispNNNN` | missing (both) | written (both) |
| `qvm-firewall list` after a `qubesd` restart | `accept` (both) | `drop` (both) |
| Named disposable started: rule in the NetVM, pings out | `accept`, 3/3 | `drop`, 0/3 |
| Disposable of an unfirewalled template | no `firewall.xml` | no `firewall.xml` |
| Backup + restore of the named disposable (bare metal) | restored, no `firewall.xml` | restored with `firewall.xml` and `drop` |

```
# stock 4.3.53, after the qubesd restart
  test-n10:
0   accept  -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.138.28.234/:
      0000 = action=accept
    PROBE test-n10 -> 10.137.0.23: 3 received, echo requests leaving test-fws: 3
# with this PR
  test-n10:
0   drop    -     -         -        -               -          -       -
    QubesDB in test-fws /qubes-firewall/10.138.38.103/:
      0000 = action=drop
    PROBE test-n10 -> 10.137.0.23: 0 received, echo requests leaving test-fws: 0
```

The restore step failed in the nested lab in both runs (`restore rc=2`, the qube was not restored), so backup and restore were repeated on a bare-metal Qubes OS 4.3.2 system with the same RPMs.

GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3166867290). Full logs and the package swap record: [proof](@@PROOF QubesOS__qubes-core-admin__1000@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-admin__1000 | Before: | Before: stock qubes-core-dom0 4.3.53 (nested lab)@@

@@FOLD QubesOS__qubes-core-admin__1000 | After: | After: qubes-core-dom0 4.3.53 with this PR (nested lab, same steps)@@

@@FOLD QubesOS__qubes-core-admin__1000 | Regression: backup | Backup + restore of the named disposable, stock then this PR (bare metal)@@

Fixes QubesOS/qubes-issues#11318

Written with AI assistance.
