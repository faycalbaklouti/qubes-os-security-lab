# Context for the patch round: REV-1047-BEN (QubesOS/qubes-core-admin#1047)

## The maintainer's review (ben-grande, review 6408810711, 18 Dec 10:31 UTC, "Haven't reviewed other commits.")
On commit 2e931e945 "vm/adminvm: add the virt_mode property" (it had `virt_mode = qubes.property("virt_mode",
default="pv", type=str, setter=qubes.property.forbidden, doc="""Virtualisation mode, always paravirtualisation ("PV")
for dom0.""")`):
- r4976157355 on `default="pv"`: "Can you query dynamically via other means? So this updates automatically once dom0 can become pvh."
- r4976159298 on the docstring: "Don't write the `pv` here, due to my request on ...#r4976157355."
ben asked for the property on 17 Dec ("Add that property to AdminVM.") after the PVH check of his "Cache PCI devices"
read virt_mode of dom0. The final series drops that check; nothing else in the PR reads dom0's virt_mode.

## Decision (plan round REV-1047-BEN-plan round 1, GPT 6.3 Astra, answered in RESPONSES.md)
Source: /sys/hypervisor/guest_type (Linux drivers/xen/sys-hypervisor.c guest_type_show(): "PV", "PVH", "HVM";
Documentation/ABI/testing/sysfs-hypervisor-xen, Linux 4.13). Rejected: libvirt (libxlAddDom0 sets the Domain-0 OS type
unconditionally; live R4.4 shows <type>linux</type>), xc domain_getinfo "hvm" flag (1 for HVM and PVH alike, needs the
VMM connection), xl list -l (subprocess; libxl falls back to HVM without /libxl/<domid>/type).
Unavailable (OSError, as off Xen): AttributeError, which _serialize_property answers as "default=True type=str "
(no value). No offline-mode special case: the read needs no VMM connection (like AdminVM.start_time's /proc/uptime).

## The series (12 commits; only the first two are new; range-diff vs the PR head in range-diff.txt)
- 0001 rewrites commit 1 (same subject, new body); 0002 is the new tests commit; the ten later commits are cherry-picked
  unchanged (same patch-ids, authors, dates, messages; ben's carried "Cache libvirt device nodes" still equals his
  fe4b39ea on #855 by patch-id, author, date and message).

## Changes after patch round 1 (RESPONSES.md of REV-1047-BEN-patch round 1)
- The property returns "" instead of raising AttributeError when the guest type can't be read (OSError), so code that
  reads virt_mode of any qube works for dom0 off Xen too; the docstring says so. Tests assert "" for a missing file and
  for a generic OSError.
- Rejected: moving the PVH-check removal into "Cache PCI devices" (ben asked on #855 to keep our changes in separate
  commits "so we can see what differs").
- Commit messages reworded as the critic proposed.

## Changes after patch round 2 (RESPONSES.md of round 2)
- Commit messages reworded as the critic proposed; the tree is the same (6dc3a3e5).
- The intermediate failures at "Cache PCI devices" are the same four as on the PR head; they are disclosed in the PR body
  and in our comment on #1047, which also asks ben about that commit's history; out of scope for this revision.

## Evidence (head 87c1e5b2, tree 6dc3a3e5)
- Unit as in round 2 (tree unchanged since).
- Live R4.4 lab, PV dom0, package built from tree 6dc3a3e5 (RPM r1047rev2), checked alone: qvm-prefs dom0 virt_mode
  prints "pv"; admin.vm.property.Get answers "default=True type=str pv"; GetAll lists 14 properties with the virt_mode
  line; qvm-ls shows dom0|pv; qvm-prefs dom0 virt_mode pvh is refused ("cannot be set"); stock package restored after.
- Block, PCI and USB listing outputs are identical with this package and the PR head package (sessions rev2-a,
  prhead-c, rev2-b). A PVH boot of the lab overlay is being tried; the mocked PVH case stays the unit test's.
