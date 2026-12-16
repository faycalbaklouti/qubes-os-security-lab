BLOCKING: none

NON-BLOCKING:
- Smallest fix | Save the inherited rules when the disposable's directory exists, unless reloading already yields the same rules. The diff does only that.
- State ownership | `Firewall.clone()` owns the in-memory copy (`qubes/firewall.py:469–482`). The new handler compares once at `qubes/vm/dispvm.py:655` and calls `save()` at line 656. Expiry filtering and scheduling remain exclusively in `Firewall.save()` at `qubes/firewall.py:525–533,554–560`.
- Existing helpers | I searched for `firewall.clone()`, `firewall.save()`, firewall comparisons, `has_firewall`, creation handlers and disposable fixtures. The patch reuses `Firewall.__eq__()`, `load()`, `load_defaults()`, `save()` and `TC_00_DispVM._create_dispvm()` (`qubes/tests/vm/dispvm.py:934–949`).
- Deletions | None. Keep the comparison because an unconditional save creates a file and emits an event for default rules. Keep `test_034_inherited_firewall_saved` (`qubes/tests/vm/dispvm.py:1146–1158`): it reloads a real file and checks the inherited drop rule. It tests persistence, not the guard.
- Scope | No existing operators, defaults, public APIs or tests change. Saving nondefault rules emits `firewall-changed` and schedules expiry for temporary rules. The documented callback after disposable removal remains a separate defect. The recorded suite has the same 14 failures and 36 errors as the base, with one additional passing test.
- Reviewed tree | `f8a23152675d8f26384a7054a3f8053ad809068f` matches the supplied diff exactly.

CHOICE: n/a

VERDICT: ship
