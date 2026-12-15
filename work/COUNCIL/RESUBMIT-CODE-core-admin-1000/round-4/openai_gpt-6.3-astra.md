BLOCKING: none

NON-BLOCKING:
- The smallest fix is to save the inherited rules once the disposable's directory exists, only if reloading would lose them. The diff does only that. | Keep `qubes/vm/dispvm.py:649-656`.
- `Firewall` owns the rules, their comparison and persistence (`qubes/firewall.py:460-560`). `DispVM.__init__()` clones them at `qubes/vm/dispvm.py:442`. The new handler compares once at line 655 and saves once at line 656. | No duplicate filtering, expiry calculation or scheduling to remove.
- I searched for `firewall.clone`, `firewall.save`, `Firewall(self)`, firewall comparisons, `firewall_conf` and `domain-create-on-disk`. The handler reuses `Firewall.load()`, `__eq__()` and `save()`, and the existing event fired at `qubes/vm/qubesvm.py:2691`. | Keep the comparison. Removing it would write a file and emit `firewall-changed` even for default rules.
- `qubes/tests/vm/dispvm.py:1146-1158` uses the existing `_create_dispvm()` fixture at line 934 and checks a fresh load from disk. The recorded test fails on the base, passes on the reviewed tree and fails again after reverting the fix. | Keep the whole test. It checks persistence rather than a guard.
- No existing operator, default, public API or test changes. Saving differing rules invokes the existing change notification and expiry scheduling. The live logs show both disposable types reloading `accept` before the fix, `drop` with it and `accept` after reverting it. | No further deletion. The live run did not establish temporary-rule expiry behavior or the default-rule `qvm-run --dispvm` case on the patched package.

CHOICE: n/a

VERDICT: ship
