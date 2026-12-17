BLOCKING: none

NON-BLOCKING:
- Smallest fix | Count each deferred grant under the same lock that protects its insertion. The diff does only that, plus the required packaging change.
- State ownership | `gnttab_add_deferred()` owns enqueue accounting in `drivers/xen/grant-table.c:575-582`. The list insertion is at 576, the increment at 577, and the existing timer scheduling at 578-581. The old increment at 582 is removed. No duplicate accounting or scheduling remains.
- Existing helpers | Searched the supplied diff and repository guide for `deferred_count`, `atomic64_inc_return`, `gnttab_list_lock`, `deferred_list`, `deferred_timer` and `%autopatch`. The fix reuses the existing lock and atomic operation. `kernel.spec.in:148` registers the patch through the existing `%autopatch -p1` mechanism, consistent with [#1344](https://github.com/QubesOS/qubes-linux-kernel/pull/1344).
- Removals and tests | Neither hunk can go. No new branches, test fixtures or guard-only tests. The supplied context reports live package testing; I did not independently rerun it.
- Scope | No changes to operators, defaults, timer intervals, warning policy, public interfaces or existing tests. The debug counter now reflects the increment at enqueue time.

CHOICE: n/a

VERDICT: ship
