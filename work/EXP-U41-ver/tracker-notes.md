# EXP-U41-ver tracker notes (non-security or unconfirmed findings; no public item)

Non-security submissions are stopped (user, 14 Dec), so these stay in the tracker.

## EXP-U41-03: functional defects in qubes-core-admin#1013 (bug, not security)

The finder's container tests (`EXP-U41/finding-03`) report PF/VF conflicts, a VF lease kept after a failed start, an unpackaged file in the spec and a rebase/CI break. These are review remarks on someone else's open PR, which maintainers have already asked to redesign. Under the few-unsolicited-reviews rule they stay here and are dropped from the #1013 comment. The verifier didn't re-run them, because none affects security.

## EXP-U41-04: xe PF and async VF FLR (source reading only, not confirmed)

On mainline, `xe_pci_sriov_configure()` disables VFs through `pf_disable_vfs()` -> `pci_disable_sriov()` with no `pci_vfs_assigned()` check (igb has one, `igb_main.c` l.3727 in v7.4-rc7). Turning SR-IOV off is a dom0 root action, so on its own it isn't a boundary crossing. The finder's guest-triggered FLR race is unexecuted: the lab has no SR-IOV Intel GPU. Verdict: unconfirmed, tracker only, revisit if SR-IOV GPU hardware becomes available. Sources: `logs/xe_pci_sriov.mainline.c`.

## EXP-U41-05: Xen assign_device() has no PF/VF checks (refuted as security)

Xen stable-4.19 `xen/drivers/passthrough/pci.c`: `device_assigned()` only checks that the device belongs to the hardware domain or dom_io, and `assign_device()` refuses broken devices. Neither looks at a PF/VF relationship. Only dom0 can call it (XEN_DOMCTL_assign_device), and dom0 is trusted under the Qubes threat model. Assigning a VF while the PF stays in dom0 is how SR-IOV passthrough is meant to work. No security impact. Source: `logs/xen-pci.stable-4.19.c` (GitHub mirror xen-project/xen, branch stable-4.19).
