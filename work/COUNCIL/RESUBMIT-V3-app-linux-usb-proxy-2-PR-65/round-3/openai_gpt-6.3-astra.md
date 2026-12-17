BLOCKING:
- `qubesusbproxy/core3ext.py:619-628` | Remove the assumption that an uncached port is unattached. If QubesDB already reports an attachment, substituting `None` makes `qubes/ext/utils.py:188-192` classify the port as added but unattached. Lines 93-110 then queue another matching assignment. An `ask-to-attach` assignment can prompt the user before the busy-port check runs (`core3ext.py:582-589,737`). | Keep the per-port hold and replay without advertising a busy port as available.
- `qubesusbproxy/tests.py:1122-1147` | The resolver mock hides that extra assignment. The test requires a `device-added:usb` event but never checks what the resolver received, unlike existing tests 013 and 016. | Keep the cache timing and duplicate-event checks. Drop the assumption that an uncached port must be announced during the call.

NON-BLOCKING:
- Smallest fix | List cached attachments with their actual backend, commit attachment changes only after successful calls, and reconcile changes observed during those calls. The diff goes further by advertising an uncached busy port as unattached.
- State ownership | `USBDeviceExtension` owns the cache and pending calls (`core3ext.py:525-529`). `on_qdb_change` filters observations at 608-629, `_hold_port` and `_release_port` manage pending calls at 631-644, and the listing reads the cache at 690-695. Attach and detach reserve, commit and release at 737, 757-759 and 776, 790-792 respectively. Event comparison and scheduling remain in `utils.device_list_change`.
- Existing helpers and fixtures | Searched both USB proxy and core-admin utilities for `compare_device_cache`, `device_list_change`, `autoattach_locks`, and attachment lookup. The existing lock covers frontend startup, not individual backend ports. `added_assign_setup`, `get_qdb`, `TestQubesDB` and the resolver mocks already cover the relevant fixtures.
- Remaining tests | Keep 031-033 and 035-037. Test 037 exercises a guard but also establishes that a second detach never reaches the backend. The supplied mutation results distinguish the hold, replay and refusal cases.
- Other behaviour | Concurrent calls on one port now raise `QubesUSBException`. Removing that check would let two calls share and pop one pending entry. No defaults or existing assertions change. The shared fixture gains `qid` and `virt_mode` at `tests.py:675-676`.

CHOICE: n/a

VERDICT: shrink
