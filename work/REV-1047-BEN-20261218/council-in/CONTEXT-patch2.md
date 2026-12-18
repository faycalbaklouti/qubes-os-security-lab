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

## Evidence (revised head 9d84f8eb, tree 6dc3a3e5)
- Per-commit modules: pass everywhere except "Cache PCI devices": 4 failed (the same four as before this revision:
  test_000_unsupported_device, test_001_list_attached not-dom0, test_001_unsupported_path,
  test_003_list_attached_device_not_in_sysfs), 99 passed. Head: 106 passed, 2 skipped, 26 subtests.
- New test arms: main 5 failed; fixed-"pv" commit 4 failed, 1 passed; revision passes; fix reverted 5 failed.
- pylint 10.00/10; mypy: the same 3 pre-existing errors as the PR head; black clean.
- Live R4.4 (PV dom0), from the previous build that raised AttributeError: "pv" via qvm-prefs, Get and GetAll;
  the final build is being checked the same way.
