# Responses to council round 1 (plan), critic GPT 6.3 Astra

Author: Claude Fable 5.1. PLAN.md was revised with every accepted point.

## Blocking

1. The mdev rule misses the standard stub domain. Accepted. `Makefile.stubdom:38-45` builds qrexec only for the `full` flavour, and `xen.xml:221-225` picks the standard image for every HVM without `audio-model` or `stubdom-qrexec`, which includes the issue's reproducer and a Windows qube without QWT. The plan now starts `mdev -d` in both images and installs the vif rule outside the qrexec block (the USB rule stays conditional). Boot and hot-plug cannot handle the same interface twice: the stub domain kernel has netfront built in (`CONFIG_XEN_NETDEV_FRONTEND=y`, no modules), so `eth0` exists before init starts `mdev -d`, and `mdev -d` reports only events after it started. The handler does not mistake an unfinished boot for an unplug: it checks for the unplug marker and for `br0`, and init creates `br0` before it calls the handler.

2. The PV-driver path and backend removal. Accepted as a test requirement, with the mechanism now spelled out in the plan: `qemu-ifdown` removes the frontend node, netback unregisters its device on a frontend in state Unknown (so the route in the net qube disappears, which is why PV-driver HVMs work today), the backend directory stays Closed with `online` 1, and the mirrored removal writes `online` 0, the condition under which `xl devd` removes it (`backend_watch_callback()`). The metric: `vif-route-qubes` uses `max_domid - domid`, and the stub domain is created after its guest in `libxl__spawn_stub_dm()`, so it has the higher domid; the test records both domids and the routes. The word "harmless" is gone; the transient is measured.

3. Device identity. Accepted. The handler acts only on the vif whose xenbus node is `device/vif/0` (read from `/sys/class/net/<iface>/device/nodename`), the one QEMU's `nic0` is served from, and leaves any other vif alone, as the image does today; `qemu-ifdown` keeps removing vif 0. A guest that booted without an emulated NIC is told apart from one whose NIC was unplugged by two facts: no `br0` (init creates it only when `eth0` exists at boot, and QEMU gets a NIC only then) and the unplug marker `qemu-ifdown` will write.

4. Recovery contract. Accepted; the plan now states it: the caller gets the first error; a failed stub domain add leaves the guest's nic in place and the next removal cleans both, because the stub domain removal tolerates an absent vif; a failed stub domain removal leaves the guest's vif untouched so a retry repeats the operation; a failed guest removal after the stub domain's leaves the emulated card cut off. `remove` and `destroy` keep their force flag. Failure injection on a live system is not planned; the add-after-failed-add and remove-of-absent-vif paths are exercised by the "HVM started without a net qube" and "PV-driver HVM" arms.

5. The unchanged DHCP gateway. Accepted as a test requirement: the test flushes the guest's neighbour cache, renews the lease and runs TCP in both directions after the change; if that fails, the gateway update becomes part of the fix. The claim in the plan is now "should" with its two reasons (proxy_arp, netback MAC) and the test that decides.

6. ben-grande's integration-test request. Rejected for this lane, with the reason recorded in the plan: the orchestrator's brief states that marmarek's later comment supersedes ben's two requests, which concern the qubes-core-admin refusal code this fix replaces, and that #1029 is not revised until the two PRs exist. The integration test belongs to the qubes-core-admin rework that follows; SUMMARY.md lists it as the follow-up. qubes-vmm-xen#195's "test in core-admin" precedent is noted there too.

7. MiniOS behaviour. Accepted: the claim is withdrawn. The plan says the legacy stub domain's behaviour after this change is untested and opt-in; the lab hosts do not have `xen-hvm-stubdom-legacy` installed, so it cannot be measured here, and the PR will say so.

## Non-blocking

- Shared per-NIC conversion and existing machinery: accepted, that is the design.
- PCI analogy and source attribution: accepted; the plan now says PCI chains both domains' operations (stub domain first on add, `update_json` propagated on removal) and cites `libxl__device_add_async()` for the hot-plug flag.
- Owning repositories, one patch file in the 600+ band with its spec line, no version bump, BusyBox shell, `Requires:` cross-links, branches: accepted; the plan names `main` (4.22.0) as the PR base and `release4.3` (4.19.6) as the backport target, both checked.
- Packaging checks: accepted; host build, both stub domain images, base/fixed/reverted comparison; the Arch package carries only VM-side patches, so the libxl patch does not go into `PKGBUILD.in`.
- Maintainer attribution and the #10459 permalink: accepted; fixed in the plan. The upstream path follows the user's 16 Dec comment on #1029 (draft patch without Signed-off-by, carried in the qubes-vmm-xen PR; nothing mailed to xen-devel).
- Facts apart from predictions: accepted; "rebases there" is now "checked to apply and build on main", the line count is gone, and the libvirt call sites (`libxlDomainDetachNetDevice()` uses `libxl_mac_to_device_nic()` then `libxl_device_nic_remove()`; `libxlDomainAttachNetDevice()` calls `libxl_device_nic_add()`) and the stub domain commit b0ec6d6 are cited in the plan.
- Lead with the observable problem, wording: accepted; the plan opens with the user-visible problem and says "change of net qube".
- PR body structure: accepted for the PR texts (not changed in the plan).
