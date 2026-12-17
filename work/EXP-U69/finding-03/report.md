# xen-scsiback: a command completion can wake the teardown waitqueue after the device was freed [bug:low]

A Xen PV SCSI backend can free its per-device structure while a command completion is still waking the teardown waitqueue in that structure. This is the same lifetime pattern as the netback finding of this lane (finding-01), and in scsiback nothing in the teardown waits for a grace period, so any completion context is exposed, not only tasks.

Qubes OS builds `xen-scsiback` as a module but never configures a PV SCSI device, so Qubes systems don't run this code. On other Xen hosts that export PV SCSI devices, the frontend controls when it disconnects, and the window is two statements long. This is from source reading only, and nothing was run.

## Where it is

Identical in Linux 6.18.68 and 7.3.9 (`drivers/xen/xen-scsiback.c`):

- `scsiback_put()` calls `atomic_dec_and_test(&info->nr_unreplied_reqs)` and then `wake_up(&info->waiting_to_free)`.
- `scsiback_disconnect()` waits with `wait_event(info->waiting_to_free, atomic_read(&info->nr_unreplied_reqs) == 0)`. The condition is checked before sleeping, so a disconnect that starts right after the last decrement passes at once.
- `scsiback_remove()` then calls `kfree(info)`. If the completing context hasn't reached `wake_up()` yet, it locks a waitqueue inside freed memory.

The frontend can start the removal itself: writing an unknown state to its xenbus state node makes the backend call `device_unregister()`.

## What a fix has to do

Keep the decrement and the wake-up inside an RCU read-side critical section, and wait for a grace period (`synchronize_rcu()`) in `scsiback_disconnect()` after the wait and before the structure can be freed. Unlike netback, the scsiback teardown has no existing grace period to rely on. No patch was written for this note.

Written with AI assistance: Gemini 4 Neon found the pattern by source review, and Claude Opus 5.5 re-read the code against the netback case and wrote this note. Nothing was run.
