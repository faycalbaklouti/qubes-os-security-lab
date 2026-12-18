1. The document investigates how much control ordinary users have over their own qube through Xen device permissions. It presents a tested prototype that restricts access to privileged Xen operations while keeping inter-qube communication working, and outlines the remaining work for full user-to-root isolation.

2. In qubes where ordinary users lack administrative privileges, such as Kicksecure or `user-sysmaint-split`, members of the `qubes` group can still perform operations normally reserved for the guest kernel. The live tests show that an unprivileged process can disrupt XenStore communication. Some of the broader claims about access to kernel memory rely on source analysis alone.

3. Stage 1 adds a restricted event-channel status interface, updates `libvchan` to use it, restricts two Xen devices to root in guests, and fixes an event-channel teardown bug. Stage 2 proposes moving the remaining privileged operations behind a kernel interface or broker.

4. Simply restricting the devices would break existing `libvchan` clients and their ability to detect when a peer dies. The new interface provides the status information they need without granting unrestricted hypercall access. Other applications still require direct access to the remaining devices, so those restrictions need a separate design.

5. I would ask:
   - Can the opening distinguish the capabilities demonstrated live from those inferred from source?
   - Has the proposed package upgrade order been tested with existing templates, older kernels and a non-root GuiVM?
   - Does the claim that Stage 1 blocks raw hypercalls for guest root also apply to kernels booted inside the VM? Section 4.2 says those retain `xen_privcmd.unrestricted`.
   - Can the missing test script be published so another maintainer can reproduce the results?
   - What supports calling Stage 1 low-risk and ready for immediate deployment given the untested rollout?

6. I would have skimmed or skipped these sentences:

   > A different lab fix for the same code path exists in `<lab>/tcb/linux-6.18` commit `11c76c1a8`; only one of the two should go upstream.

   > The first version of this patch returned `VCHAN_DISCONNECTED` in that case, which would have broken every vchan in a VM running a kernel without the ioctl (`opus-review/logs/R1-vchan-unit-track0002.log`).

   > `bins/hardened/libvchan-xen.so.1` (`sha256=ae9b1daf21aa6f9193f166c73cc93ba42ffc940c6244b9c550d74d6b0842e921`, packed into `initrd/track14-initrd.gz`) was built from clean upstream `qubes-core-vchan-xen` `main` (`6a629c8`) plus the revised `patches/0002-qubes-core-vchan-xen-use-IOCTL_EVTCHN_STATUS.patch` inside `localhost/live-r43-fc41:latest`.

   > (Historical note: `logs/03a-vchan-peer-server.log` and `logs/03b-vchan-hardened-client.log` recorded the earlier run against the first `0002`; `logs/04`, `logs/05`, and `logs/06` below run the rebuilt revised `0002` and live pre/post `IOCTL_EVTCHN_BIND_STATIC` harness.)

7. Yes, if there were a collapsed “Testing and verification” section. I would want to see the before-and-after XenStore result, peer-death detection and old-kernel fallback. The rendered document already exposes the full traces inline, so I had to scan through them to find those results.
