BLOCKING: none

NON-BLOCKING:
- Smallest fix | Mirror guest NIC hotplug onto the matching stubdomain vif, using its actual backend on removal and the guest's assigned device ID on attachment. The diff does only that, including recovery from partial failure.
- State ownership | `libxl__device_nic_add()` owns attachment (`libxl_nic.c:351–375`), and `libxl__initiate_device_nic_remove()` owns removal (`510–550`, dispatched at `825`). Stubdomain lookup occurs at `359,515`. The shared vif lookup at `320–336` serves `396,520`. The conversion at `libxl_dm.c:2092–2101` serves startup at `2112` and hotplug at `libxl_nic.c:392`. Only hotplug clears the backend name at `394`.
- Scheduling | Guest attachment at `libxl_nic.c:361,373` follows mutually exclusive paths. Stubdomain attachment at `436` follows either `399` or `425`. Shared removal setup at `338–349` serves replacement at `410`, rollback at `470,492` and ordinary removal at `534`. Guest removal at `522,549` handles absence and successful stubdomain removal respectively.
- Existing machinery | I searched `libxl_device.c`, `libxl_internal.h`, `libxl_dm.c`, `libxl_nic.c`, `libxl_pci.c`, `libxl_usb.c`, `libxl_disk.c` and packaging patch `0605`. Keep the existing device lookup and conversion helpers, `TAP_DEVICE_SUFFIX`, asynchronous add, generic removal and custom removal macro. The packaging repository has no unit-test fixtures.
- Deletions and tests | None. The separate rollback operation object is gone. Reusing `dm_aodev` at `libxl_nic.c:492` follows the repeated-preparation contract in `libxl_internal.h:2729–2735`. Keep the separate continuations: rollback attempts guest cleanup even after stubdomain cleanup fails, whereas ordinary removal stops. No tests were added or changed, so none exercise only a guard.
- Scope | No existing operator, NIC default, public signature, domain creation or domain teardown behavior changes. Public NIC remove and destroy retain their force settings. The new behavior applies to every stubdomain, including untested MiniOS. An already-running Linux stubdomain needs a restart to pick up the companion bridge handler.
- Verification | The supplied artifacts match packaging tree `6f8017498923c7ababc38affc114d85e1a261e3a` and Xen tree `b59cb12dd6c6551e2f0c5bc65e47b1f6fcb9a35d`. The 4.22 application check, Xen reverse check, inner whitespace check and both commit checks passed. Both shape checks passed. The five inner warnings cover size and repeated statements serving distinct callback paths. I reviewed rollback statically; these checks do not establish live hotplug or recovery.

CHOICE: n/a

VERDICT: ship
