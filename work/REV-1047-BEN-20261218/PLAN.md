# PLAN: REV-1047-BEN, ben's review of QubesOS/qubes-core-admin#1047 (virt_mode of dom0)

## Problem
Commit 2e931e945 "vm/adminvm: add the virt_mode property" gives AdminVM a fixed `virt_mode` of "pv" (a
`qubes.property` with `default="pv"`, setter forbidden). ben (review 6408810711, 18 Dec 10:31 UTC) asks to query the
mode dynamically, so it "updates automatically once dom0 can become pvh" (r4976157355), and to drop "pv" from the
docstring (r4976159298). Nothing else in the PR reads dom0's virt_mode; ben asked for the property on 17 Dec.

## Options for the source of dom0's mode
A. Linux sysfs `/sys/hypervisor/guest_type` (drivers/xen/sys-hypervisor.c `guest_type_show()`: "PV", "PVH", "HVM";
   documented ABI, Documentation/ABI/testing/sysfs-hypervisor-xen, Linux 4.13). One small file read, the exact word,
   lowercased to the values QubesVM.virt_mode uses. Needs no libvirt or Xen connection. Missing off Xen.
B. Xen domain info `app.vmm.xc.domain_getinfo(0, 1)[0]["hvm"]` (xc.c: `!!(flags & XEN_DOMINF_hvm_guest)`). Xen's own
   flag, used by QubesHost.get_vm_stats(). But the flag is 1 for HVM and PVH alike, so the code must map it
   ("hvm" -> "pvh" because dom0 can't be HVM), writing "pv"/"pvh" literals again. `vmm.xc` goes through `is_xen`,
   which opens the libvirt connection, and raises in offline mode.
C. libvirt `lookupByID(0).XMLDesc()` `<os><type>`: libvirt's libxl driver sets `def->os.type = VIR_DOMAIN_OSTYPE_XEN`
   for Domain-0 unconditionally (src/libxl/libxl_driver.c, libxlAddDom0), so it reads PV on a PVH dom0 too. Rejected:
   it doesn't follow the mode, and the PR is about cutting XMLDesc calls.
D. `xl list -l 0`: a subprocess, and libxl decides PVH vs HVM from /libxl/<domid>/type in xenstore, which dom0 lacks.
   Rejected.

Choice: A. It reports the mode itself instead of a flag we translate, and it costs one sysfs read with no connection.

## Shape of the code (AdminVM)
- Replace the `qubes.property` block with a `@qubes.stateless_property def virt_mode(self) -> str`, next to `icon`:
  read-only (setter forbidden), never saved, type str for the Admin API. Same decorator as AdminVM.start_time, which
  reads /proc/uptime the same way (open(..., encoding="ascii")); QubesHost.cpu_family_model reads /proc/cpuinfo.
- No cache: the call is rare (property Get/GetAll of dom0) and the read is cheap; nothing to keep in step.
- File missing (not on Xen, as in the unit-test container): raise AttributeError, as VMMConnection.xs and .xc do
  outside Xen ("xs object is available under Xen hypervisor only"). The Admin API already answers a property without
  a value with "default=True type=str " (_serialize_property), and qvm-prefs prints nothing. No mode is invented.
- Offline mode: no special case. The read needs no VMM connection, like start_time and cpu_family_model; offline
  mode means "do not connect to the VMM". Other OSErrors propagate (unexpected; qubesd logs them).
- Docstring: what the value is and where it comes from, without naming a mode.

## Tests (own commit, after the fix; C4.7)
qubes/tests/vm/adminvm.py, TC_00_AdminVM, `test_002_property_virt_mode` beside `test_001_property_icon`: mock
builtins.open with mock_open as tests/app.py test_040 does: "PV\n" -> "pv", "PVH\n" -> "pvh", the path read is
/sys/hypervisor/guest_type; FileNotFoundError -> no attribute. Mocked on every host, since the suite also runs inside
qubes (see "tests: adjust expected AdminVM.run_service() when running tests in Qubes"). Arms: fails on main (no
property), fails on the current commit (fixed "pv"), passes on the new one.

## Series
Rewrite commit 1 only, keep its subject; insert "tests: cover the virt_mode of dom0" right after it; re-parent the
other ten commits unchanged (same trees relative to their parents, same patch-ids, messages, authors, dates).
ben's carried "Cache libvirt device nodes" gets a new id, so the item maps it again to fe4b39ea. resubmit_apply.py
holds any revision with a commit not authored by us; carried-commit support exists only in post_apply.py. Say so in
the item for the orchestrator.

## Texts
PR body: only the AdminVM line changes (prose_writer.py --kind pr-body for that line, one cut-only round, style-check).
Replies: one in each of ben's two review threads (kind reply, in_reply_to), after the revision is pushed.
No question to ben: option A needs no connection, so there is no trade-off to put to him.

## Verification
Unit: the new test's three arms; device and adminvm modules at each new commit; whole suite vs the PR head; black,
pylint, mypy. Live, R4.4 nested lab (my overlay of the kept image): package built from the branch, `qvm-prefs dom0
virt_mode` and admin.vm.property.Get answer "pv" on a PV dom0, PCI/block/USB listings match, timings in the PR's
range; then one attempt to boot the overlay with dom0=pvh (the lab has an emulated VT-d) to see "pvh". R4.3 bare
metal: the property isn't on release4.3; read /sys/hypervisor/guest_type there (read-only) to show the source.

## Decision after plan round 1 (REV-1047-BEN-plan, GPT 6.3 Astra; RESPONSES.md there)
Option A. Changes from the round: the property catches OSError (not only a missing file) and raises AttributeError
"virt_mode is not available"; the test also covers a generic OSError and the refused assignment; four unit arms; live
before/after with the stock, current-head and revision packages (Get, GetAll, qvm-prefs); the PR body keeps its text
except the facts the revision changes (AdminVM line via prose_writer, unit counts, proof link, disclosure), then one
cut-only round on the whole body.
