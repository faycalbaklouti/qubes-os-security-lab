BLOCKING:
- `qubes/vm/appvm.py:61-85,213-218` and `qubes/vm/dispvm.py:926,940-942` | A later pre-set handler can reject the change after `active_template` has been written. The [property setter](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8/qubes/__init__.py#L251-L275) provides no rollback. The old template then remains explicit, and `apply_deferred_template()` returns without clearing it when both templates match (`qubes/vm/appvm.py:95-106`). | Remove both production hunks. Leave deferral in `template_changed()` and defer retagging in the Whonix and Kicksecure extensions until the template takes effect.
- `qubes/tests/vm/appvm.py:91,94-102,126-127` | Line 91 exercises the existing `auto_cleanup` refusal, which runs before the new write. It cannot detect a later veto. The observer tests real event ordering but requires the proposed core behaviour rather than checking when tags change. | Remove the additions. Keep the existing shared `defer_tpl()` tests.

NON-BLOCKING:
- `template_changed()` owns the deferred state. The patch checks equality and power state twice (`qubes/vm/appvm.py:66,79-81`), through the AppVM handlers at lines 218 and 225 and the DispVM handlers at `qubes/vm/dispvm.py:940,961`. | Keep the original single decision after the property change succeeds.
- Searched `active_template`, `property-pre-set:template`, `defer_tpl`, and the NetVM handlers. `get_active_template()` reads the effective template (`qubes/vm/qubesvm.py:401`); `apply_deferred_template()` applies it at shutdown. The NetVM precedent records a feature specifically for paused qubes (`qubes/vm/mix/net.py:613-619`). | Keep the existing helpers and shared fixture. The NetVM precedent does not establish rollback for template writes.
- No declared defaults or comparison operators change. The patch changes what every `active_template` listener observes: on the first running change from A to B, the assignment reports A to A instead of B to A. | Preserve the existing property event semantics. No core-admin change is needed for the reported tagging symptom.

CHOICE: n/a

VERDICT: shrink
