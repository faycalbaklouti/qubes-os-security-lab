BLOCKING:
- `qubesusbproxy/core3ext.py:754-755` | A failed detach does not prove the device remains attached. `qubes-rpc/qubes.USBDetach:12-43` disconnects it before reset and driver probing can fail. Meanwhile, `src/usb-export:150-169` clears `connected-to`, and `qubes.ext.utils.device_list_change:81` replaces the backend's port map. Looking it up again at line 755 can overwrite that newer state and list a disconnected device as attached. | Remove the second lookup. Confine rollback to the original port map, as the attach handler already does at lines 700-701 and 717.

NON-BLOCKING:
- The smallest fix for the original regression is to construct the port with the cached backend rather than the frontend. The diff also restores cached listing and handles failed operations, both relevant to bringing back the reverted change. | Keep the backend selection at `qubesusbproxy/core3ext.py:655-660`.
- `USBDeviceExtension` owns `devices_cache`. `on_device_list_attached` filters it at lines 655-657 and resolves the backend at 658-659. Attach writes at 700-701 and rolls back at 717; detach writes at 744 and rolls back at 755. No new scheduling occurs. | Keep one lookup per operation.
- I searched `core3ext.py`, `qubesusbproxy/utils.py`, `qubes.ext.utils` and `tests.py` for cache traversal, attachment lookup and fixture setup. `device_list_change` replaces the map; `detach_attached_devices_on_shutdown` traverses it but also clears entries and sends events. Neither is a read-only listing helper. | Keep the listing loop and existing `added_assign_setup` fixture.
- `qubesusbproxy/tests.py:1038-1096` covers backend RPC routing, exclusion after failed attach and continued visibility after failed detach. None tests only a guard. The last test assumes the attachment has not changed during the RPC. | Keep all three tests.
- Relative to reverted `main`, listing now uses cached state instead of scanning running backends and reading each attachment. The frontend running check and equality comparison remain. No defaults, public options or existing tests change. The supplied results cover unit tests only. | Keep the verification claim limited to those results.

CHOICE: n/a
VERDICT: shrink
