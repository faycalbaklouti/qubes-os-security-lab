BLOCKING: none

NON-BLOCKING:
- The smallest fix is to list attachments against their cached backend, commit changes only after successful calls, and defer conflicting QubesDB notifications until those calls finish. | The diff does that. The additional refusal of overlapping calls protects the same port state.
- `qubesusbproxy/core3ext.py:617-624` preserves an uncached port's actual QubesDB attachment. Both `qubes/ext/utils.py:189-192,93-98` and `qubesusbproxy/utils.py:140-143,86-90` exclude newly discovered attached ports from automatic attachment. | Keep the membership check. An uncached port reported as busy is no longer mistaken for a free one.
- `commit-messages.txt:11-12` says only the caller reports success. An uncached port first discovered during attachment can still generate a second event. | Delete “, so only the caller reports a successful attach or detach”. Keep the documented limitation.
- `USBDeviceExtension` owns the state in `qubesusbproxy/core3ext.py:525-528`. `on_qdb_change` filters pending changes at 608-624. `_hold_port` reserves the port at 626-634, and `_release_port` reconciles it at 636-639. Attach uses them at 732 and 751-754; detach at 771 and 784-787. Listing filters the cache at 685-690. | Keep these locations. Neither handler duplicates event scheduling.
- I searched both utility modules, the extension and its tests for cache comparison, attachment lookup, pending operations and event dispatch. `device_list_change`, `compare_device_cache`, `USBDevice.attachment`, `added_assign_setup`, `TestVM`, `TestQubesDB` and `get_qdb` already provide the shared behavior and fixtures. | Keep their reuse. No existing helper owns the pending calls.
- `qubesusbproxy/tests.py:1066-1206` covers backend routing, failed calls, event suppression, reconciliation, unplugging and concurrent calls. Test 037 checks that a second detach never reaches the backend, beyond checking the exception. | Delete no tests. Test 034 now exercises a cached port. No existing assertions were weakened.
- The public changes are cached attachment listings and refusal of overlapping operations on the same backend port. No defaults or assignment operators change. The existing fixture gains `qid` and `virt_mode` at `qubesusbproxy/tests.py:675-676`. | No further cuts. The supplied diff and messages match Git tree `642897d892276198766e2c2bbf492238a79b32f6`. I did not rerun the reported tests.

CHOICE: n/a

VERDICT: ship
