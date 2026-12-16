BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reuse the boot setup for replacement vif 0 in both images, and discard that vif when no emulated NIC needs it. The diff does only that.
- State ownership | `rootfs/init:74-77` owns bridge creation and boot setup. `rootfs/init:30` starts the listener, and `rootfs/gen:109-110` installs the helper and selects Ethernet add events. `rootfs/vif-ifup:6-7,12-19` alone selects vif 0, checks whether it is needed and configures the uplink. `rootfs/init:128-129` detects unplug; `rootfs/qemu-ifdown:5-7` records it and owns teardown. Neither operation is duplicated.
- Existing helpers | I searched `rootfs/` and `helpers/` for `brctl`, `mdev`, `nic0`, `device/vif` and the MAC addresses. `rootfs/qemu-ifup:3-7` configures the other bridge port, with a different MAC and link order. Keep the shared uplink helper and reuse of `qemu-ifdown`, consistent with the [existing teardown](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/commit/b0ec6d6157a77f07bb420dd25fd25d061a3a93ac).
- Deletions | None. The bridge survives unplug, so the marker and missing-bridge check cover different cases. `Makefile.stubdom:18` keeps the helper in the image prerequisites. There are no added tests, guard-only tests or existing unit fixtures to remove.
- Behavior beyond the bug | The standard image now runs `mdev` by default. Boot also checks the Xen device identity before bridging. USB handling, DHCP settings, public interfaces and existing tests are unchanged.
- Verification | The checkout matches tree `fadc6a4ff72fb72b231c229ceb53dda82a6d57ba` and the supplied diff exactly. `git diff --check` passed. The available live log ends during the patched run; this shape verdict does not establish end-to-end success.

CHOICE: n/a

VERDICT: ship
