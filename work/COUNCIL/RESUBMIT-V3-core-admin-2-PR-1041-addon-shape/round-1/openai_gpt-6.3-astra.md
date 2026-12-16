BLOCKING: none

NON-BLOCKING:
- Smallest fix | Both diffs do only what is needed: skip template-event tagging while the qube isn't halted and let the existing reset handler apply the change.
- State ownership | `template_changed()` and `apply_deferred_template()` own deferral in `qubes/vm/appvm.py:61-100`. The only new filters are `qubeswhonix/__init__.py:287-290` and `qubeskicksecure/__init__.py:77-80`. Each guards an independent extension. Neither schedules work or stores template state.
- Reuse | I searched both modules for `is_halted`, `active_template`, tag helpers and event registrations. Each goes from zero to one `is_halted()` check. Keep `apply_tags_and_features()` at Whonix line 178 and `apply_tags()` at Kicksecure line 30 unchanged. Their `check_with_template()` lookups already follow the active template, and their domain-load callers still need them while running.
- Deletions and tests | Delete nothing. Neither patch changes tests. The external `TC_90_AppVM` harness records observable tags and features rather than merely exercising a guard, but asserts nothing. Its traces support the fix; live Qubes 4.4 verification remains outstanding.
- Behaviour beyond tagging | Whonix also defers setting `gui-events-max-delay` to 100. Cancelling a pending switch to Whonix therefore leaves an absent feature absent. The guard also skips reconciliation on a same-template assignment while running. No existing operator, default value, packaging requirement or test changes.
- Reviewed trees | Whonix `523202b52a32803b21645df33663d1fe030848cc` and Kicksecure `e0c702f585376174924958a15f3f1242fd367788` match the supplied patches.

CHOICE: n/a

VERDICT: ship
