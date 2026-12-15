BLOCKING: none

NON-BLOCKING:
- Save inherited rules when the disposable's directory exists and a fresh load would return different rules. The diff does only that. | Keep `qubes/vm/dispvm.py:649-656`. Removing the comparison would create `firewall.xml` for default disposables and broke 16 existing tests in the recorded unconditional-save trial.
- `Firewall` owns the rules and persistence (`qubes/firewall.py:445-560`). `DispVM.__init__()` clones them at `qubes/vm/dispvm.py:442`. The new handler compares them once at line 655 and saves once at line 656. | Keep both lines. No duplicate cloning, filtering or expiry scheduling.
- I searched for `firewall.clone()`, `firewall.save()`, `firewall_conf`, `has_firewall()`, `domain-create-on-disk` and `_create_dispvm()`. | Keep the existing `Firewall.__eq__()`, `load()` and `save()` calls and the fixture at `qubes/tests/vm/dispvm.py:934-949`.
- `qubes/tests/vm/dispvm.py:1146-1158` checks a fresh disk load against the template's drop rule. The recorded test fails on base and revert and passes on the reviewed tree. | Delete no tests or hunks. No test merely exercises a guard.
- The save emits `firewall-changed` and schedules expiry through the existing implementation. Default rules, comparison semantics, public APIs and existing tests are unchanged. | No further removal. The live package result was unavailable at review time.

CHOICE: n/a

VERDICT: ship
