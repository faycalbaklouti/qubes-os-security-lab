# PATCH-SPEC for EXP-U69-03 (for Claude patch writer)

Read `drivers/xen/xen-scsiback.c` (`scsiback_get`, `scsiback_put`, `scsiback_disconnect`, `scsiback_remove`) in full first.

## Owner and invariant
`struct vscsibk_info` must not be freed by `scsiback_remove()` until the final `scsiback_put()` has finished `wake_up(&info->waiting_to_free)`.

## Required fix (in words)
- In `scsiback_put()` (`drivers/xen/xen-scsiback.c:200-204`), protect the decrement-and-wake with `info->waiting_to_free.lock` (`spin_lock_irqsave(&info->waiting_to_free.lock, flags)` around `if (atomic_dec_and_test(&info->nr_unreplied_reqs)) wake_up_locked(&info->waiting_to_free);` and `spin_unlock_irqrestore()`), OR switch `info->waiting_to_free` to a `struct completion` (using `complete()` in `scsiback_put()` and `wait_for_completion()` in `scsiback_disconnect()`, or keeping `wait_event` plus an empty `spin_lock_irq(&info->waiting_to_free.lock); spin_unlock_irq(&info->waiting_to_free.lock);` barrier in `scsiback_disconnect()` right after `wait_event()` returns).
- The `spin_lock_irqsave` + `wake_up_locked` in `scsiback_put()` paired with an empty `spin_lock_irq` / `spin_unlock_irq` barrier after `wait_event()` in `scsiback_disconnect()` is minimal (6 lines), preserves existing `wait_event` semantics across reconnects, and works alongside `b1af36cb2350`.
