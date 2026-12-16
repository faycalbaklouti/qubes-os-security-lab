# Facts for the reply to ben-grande on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the sources named after each fact. Sources: Xen `stable-4.19` (Qubes OS 4.3 ships Xen 4.19.6, `qubes-vmm-xen` branch `release4.3`, file `version`) and Xen `master`, `tools/libs/light/`; `QubesOS/qubes-vmm-xen-stubdom-linux` at 33cfacfd (29 Nov); `QubesOS/qubes-core-admin` at 2f4ebb5d (3 Dec).

## What we answer

ben-grande, issue comment 7773044561 (16 Dec 13:54 UTC), quoting our PR body: "> The real fix belongs in libxl and the stubdomain. Interested in doing that?"

The answer is yes, with one limit on the libxl part. A reply of a few sentences, written for ben, who knows libxl, the stubdomain and Qubes' netvm code. Include no mechanics he didn't ask about, no timing promise, and no lane or process names. It ends with the disclosure sentence that the lane adds.

## What the real fix needs (sized at source level, no code written)

1. libxl gives the stubdomain its network interfaces only when it starts the stubdomain. `libxl__dm_vifs_from_hvm_guest_config()` copies the guest's NICs into the stubdomain's config as plain vifs with the same backend (libxl_dm.c 2092-2108, stable-4.19), and `spawn_stub_launch_dm()` attaches them to the stubdomain with `libxl__add_nics()` (libxl_dm.c 2758-2761).
2. A NIC hot-add or hot-remove acts only on the guest's own domain. `libxl_device_nic_add`/`_remove` come from the generic `LIBXL_DEFINE_DEVICE_ADD`/`_REMOVE` macros (libxl_nic.c 549-551), and a NIC hot-added to an HVM defaults to a PV-only vif (libxl_nic.c 97-99). Nothing in libxl_nic.c mentions the stubdomain, in stable-4.19 or in master (`grep -ci stubdom` gives 0 in both). No patch in qubes-vmm-xen `release4.3` touches libxl_nic.c.
3. qubesd changes the netvm through libvirt: `detach_network()` calls `libvirt_domain.detachDevice()` and `attach_network()` calls `libvirt_domain.attachDevice()` (qubes/vm/mix/net.py 593-651). So the stubdomain keeps its vif on the old net qube. The PR's live run shows this: the guest's new vif stays at state 1 while the stubdomain's vif to the old net qube stays at state 4.
4. libxl already has the pattern for this with PCI. A PCI hot-add is also done on the stubdomain (libxl_pci.c 1688-1692), and a PCI remove is mirrored there too (libxl_pci.c 2276-2289). The libxl part of the fix is to do the same for a NIC of an HVM that has a stubdomain: remove and add the matching vif on the stubdomain as well. The other choice is to refuse that hot-remove, which is what our PR does in qubesd for now.
5. The stubdomain sets up its network once, at boot. Its `init` bridges `eth0` into `br0` only if `eth0` exists at start, then runs `udhcpd` with the client IP, DNS and gateway from the `-qubes-net:` arguments (rootfs/init 66-97). qubesd sets those arguments when the qube starts, with `gw={{ vm.netvm.gateway }}`, the old net qube's IP (templates/libvirt/xen.xml 202-207; `gateway` is `visible_ip`, net.py 372-374). `mdev` handles only USB devices (rootfs/gen 92). So the stubdomain part of the fix has to bridge a vif that arrives later and serve the new gateway, which also needs a way for qubesd to pass the new gateway in. The vif removal is already there: `qemu-ifdown` unbinds `vif-0` and removes `device/vif/0` when QEMU reports `DEVICE_DELETED` for `nic0` (rootfs/qemu-ifdown, init 128-135). That is the path the PR relies on for HVMs with PV network drivers.
6. The stubdomain part is useful only together with the libxl part, because without libxl the stubdomain never gets a new vif.

## What we can do

- The stubdomain part: yes, as a separate PR to QubesOS/qubes-vmm-xen-stubdom-linux, tested end to end.
- End-to-end testing is possible on the lab where we already showed the bug for this PR: nested Qubes OS 4.3.2 with the Linux stubdomain, and an HVM with the issue's reproducer (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`) whose netvm changes while it runs. For this fix it also needs a patched xen-libs and stubdomain package built from `release4.3`. We haven't built either yet.
- The libxl part: we can't post patches to xen-devel. Xen accepts patches only with a Signed-off-by from a real person under the DCO, and asked us on 15 Dec for bug reports without a patch. We can offer one of two things: a report on xen-devel without a patch, with the reproducer and the libxl places above, or a patch for QubesOS/qubes-vmm-xen if he'd rather Qubes carry it. We ask him which he prefers.

## Leave out

Timing, pacing, our internal process, the marmarek remark about qubes-vmm-xen PRs (it only explains why we ask), line numbers (ben doesn't need them in the reply), anything about the PR's current code.
