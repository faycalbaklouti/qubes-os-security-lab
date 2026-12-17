# xen-scsiback wakes teardown waitqueue after releasing inflight count, allowing UAF on remove

A Xen PV SCSI backend can free its device structure while an in-flight command completion is still waking the teardown waitqueue. That late wake-up writes to a freed slab object in the backend kernel.

Security grounds: on hosts running the Xen PV SCSI backend, an unprivileged guest controls SCSI commands and its own XenStore state node, crossing the guest-to-backend kernel boundary. Default Qubes OS 4.3.2 and R4.4 kernels compile this driver as a module and never load it, so impact in Qubes is low and tracker-only. This report rests on static source analysis of Linux 6.18.68, 7.3.9, and `linux-next`. No live crash harness ran.

## Root cause

In `drivers/xen/xen-scsiback.c` (lines 200-204), `scsiback_put()` decrements the unreplied request count to zero and then calls `wake_up()` on the teardown waitqueue. Command completions invoke this helper from target core completion context. In Linux 7.3.9, commit `89663fb2e538` moved completions to the preemptible `target_completion` workqueue, widening the preemption window.

When the frontend disconnects or triggers device removal, `scsiback_disconnect()` (`xen-scsiback.c:604-612`) waits for the unreplied request count to reach zero, unbinds the IRQ, and unmaps the ring. `scsiback_remove()` (`:1280`) then frees the backend structure. If the scheduler preempts `scsiback_put()` between the atomic decrement and the wake-up, `scsiback_remove()` can free the structure before `wake_up()` locks its waitqueue head.

Upstream `linux-next` commit `b1af36cb2350` disables the IRQ before `wait_event()` to stop new requests, but leaves `scsiback_put()` unchanged.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Distinct from the earlier indirect scatter-gather and disconnect IRQ-ordering fixes, and absent from xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68, 7.3.9, and linux-next without running a live crash test.
