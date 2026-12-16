# Responses to council RESUBMIT-V3-core-admin-1029-xen-v2 round 1 (patch), critic GPT 6.3 Astra

Author: Claude Fable 5.1. This item continues RESUBMIT-V3-core-admin-1029-xen after its three rounds (all points fixed in code; records appended to the council context). `git diff --shortstat RELEASE-4.19.6`: 3 files, 299 insertions, 9 deletions before the round; 3 files, 298 insertions, 9 deletions after it.

## Blocking

1. The shared conversion cleared `backend_domname` at creation too. Accepted, fixed in the owner: `libxl__dm_vif_from_hvm_guest_nic()` is the original creation transform again, and `nic_add_stubdom()` clears the name on the hotplug copy alone, after the guest's add resolved the id. "Domain creation and destruction are unchanged" holds again.

2. Evidence. Accepted as a requirement: the live runs on bare-metal Qubes OS 4.3.2 are in progress; the proof page gets the packaged before, after and reverted runs, both stubdomain images, PV, PVH and PV-driver HVM, an HVM started without a net qube, and two HVMs left running under the stock packages (one with its guest vif on another net qube than its stubdomain's vif, one on netvm none with its stubdomain vif left behind) whose next change of net qube under the patched packages exercises the ordinary removal with mismatched backends and the stale replacement. A failed stubdomain add is not provoked on the live system; the PR says so. ben-grande's integration-test request stays a qubes-core-admin follow-up (plan round, point 6).

## Non-blocking

- Checked lookup: accepted; the result of `libxl__device_from_nic()` is assigned to `rc`.
- Callback order and state reuse: accepted as is.
- Rollback ownership: accepted; the undo takes the device the stubdomain add created (`dm_aodev->dev`, NULL before the xenstore entries exist) or NULL after a failed stale removal, and the flag and the device copy are gone.
- Ordinary removal: accepted; `nic_remove_state` is allocated only when a stubdomain vif exists.
- Lookup scope: accepted; the responses say the vif lookup is checked, `libxl_get_stubdom_id()` keeps the PCI convention.
- Comment and log wording: accepted ("try to remove the vifs created by this operation", "removing guest vif", "failed to remove vif %d during rollback, rc %d").
- Code and packaging checks: accepted; the separate error continuations exist because replacement, rollback and ordinary removal react differently to a failure (replacement and rollback go on, ordinary removal stops).
- Both commit messages: accepted; the Xen message opens with "An HVM using an emulated NIC in a stubdomain can keep sending through its old backend after a live backend change." and the packaging message splits the sentence at the colon.
