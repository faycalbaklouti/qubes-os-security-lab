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

## Evidence so far
- Unit (CI container, Fedora 45, Python 3.15.2, pytest 9.1.1): test_002_property_virt_mode fails on main (3 failed),
  on the fixed-"pv" commit (4 failed), passes on the revision, fails with the fix reverted (3 failed).
  Device and adminvm modules at each commit: pass everywhere except "Cache PCI devices" (pre-existing, disclosed):
  now 5 failed / 99 passed / 24 subtests vs 4 / 98 / 21 before, because ben's handler at that commit reads
  vm.virt_mode before its AdminVM check, and in the container dom0's virt_mode has no value (file missing). The next
  commit drops that check. Whole suite: same 103 failures as the PR head; 988 passed vs 987.
- black clean on qubes/, pylint 10.00/10 on both files, mypy: the same 3 pre-existing errors as the PR head.
- Scratch check (not committed): with the file missing or an OSError, admin.vm.property.GetAll dom0 lists all 14
  properties, virt_mode as "default=True type=str ".
- Live R4.4 nested lab (Qubes 4.4.1 Rdevel, Xen 4.22.0, Linux 6.18.68, PV dom0): stock package: no such property;
  PR head package: "pv" (fixed); revision package: "pv" (from the kernel). Set refused on both.
