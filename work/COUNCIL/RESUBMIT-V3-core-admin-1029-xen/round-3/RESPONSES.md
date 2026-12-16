# Responses to council round 3 (patch, QubesOS/qubes-vmm-xen), critic GPT 6.3 Astra

Author: Claude Fable 5.1. `git diff --shortstat RELEASE-4.19.6`: 3 files, 274 insertions, 9 deletions before the round; 3 files, 299 insertions, 9 deletions after it (one shared lookup, one shared removal setup; the repeated preparation blocks are gone).

## Blocking

1. The stale-vif lookup logged an ERROR on the ordinary path and hid read failures. Accepted, fixed in the owner: a static `nic_stubdom_vif()` first asks `libxl__device_exists()` (no log on absence, negative on a read failure), and only when the vif exists reads it with `libxl_devid_to_device_nic()`; it returns 1, 0 or the error. A negative result goes through the undo chain on add and fails the operation on removal.

2. Ordinary removal assumed the same backend for both vifs. Accepted, fixed in the owner: the removal uses the same lookup, so the stubdomain's device carries the backend recorded in xenstore for that vif (the old net qube in the upgraded-HVM case the live trace shows); when there is no stubdomain vif, the guest's removal runs alone instead of relying on the "backend already removed" path.

3. The upgrade test cannot show restored connectivity. Accepted: a stubdomain that booted from the old image has no hotplug handler, so after the package swap a change of net qube cuts such an HVM off instead of leaving it on the old net qube, until the qube restarts. The `stale2` arm's expectation and the PR text say so (fail closed until restart); working connectivity is shown with HVMs started on the new image.

## Non-blocking

- Callback lifetime, error propagation, creation and destruction, packaging: accepted as is.
- Repeated removal setup: accepted; `nic_remove_vif()` prepares and starts every stubdomain or undo removal, and the continuations stay separate because replacement, rollback and ordinary removal react differently to a failure.
- Diagnostics: accepted; the log line says "failed to attach stubdomain vif %d".
- Commit messages: accepted; the suggested sentences are in both messages.

## Process note

This item has used its three rounds; the revised patch (tree of commit 203fd1c4 in the xen tree, qubes-vmm-xen tree ba3cd4ac) is reviewed again under the item RESUBMIT-V3-core-admin-1029-xen-v2 (one patch round, then the shape round on the exact tree), with this record linked, because every blocking point was fixed in code rather than disputed.

