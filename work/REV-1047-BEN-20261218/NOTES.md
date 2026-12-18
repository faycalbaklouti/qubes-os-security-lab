# REV-1047-BEN-20261218 lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-18T10:36Z
guide read: qubes-core-admin 2026-12-18T10:36Z (references/repos/qubes-core-admin.md and families/core-admin.md)

## Owner note (C1.2), 2026-12-18T10:53Z
1. Owner: AdminVM (qubes/vm/adminvm.py), the object for dom0; its run-time values are stateless properties
   (start_time, icon) and it already asks the running system for dom0 facts (start_time reads /proc/uptime,
   _default_maxmem reads xenstore static-max).
2. Existing helpers: qubes.stateless_property (read-only, not saved, type from the return annotation);
   VMMConnection.xs/xc raising AttributeError off Xen; Admin API _serialize_property answering AttributeError as
   "default=True type=str " (no value); test idiom mock.patch("builtins.open", mock.mock_open(...)) in tests/app.py.
3. Siblings: QubesVM.virt_mode is a configured, settable property (qubesvm.py:840); dom0's mode is fixed by how it
   booted, so a run-time value is the matching shape for AdminVM.
4. Places this patch will change: qubes/vm/adminvm.py (commit 1, the virt_mode property only);
   qubes/tests/vm/adminvm.py (new tests commit). Nothing else.

## Duplication counts (C3.7)
open("/sys|/proc on base (main): 0
virt_mode definitions on base: 0, on PR head: 0
guest_type reads on base: 0
virt_mode on AdminVM: 1 definition on the PR head (the fixed qubes.property), 1 after (the stateless property);
the new code adds the first guest_type read in qubesd (no second place computes dom0's mode).


## Duplication counts, recomputed (the first grep above had a quoting slip and printed 0)
open(/sys|/proc) in non-test code: main 2, revision 3
virt_mode definitions in qubes/vm: main 1, PR head 2, revision 2
The revision adds one local-file read (the guest type) next to AdminVM.start_time's /proc/uptime and
QubesHost.cpu_family_model's /proc/cpuinfo; AdminVM keeps one virt_mode definition (QubesVM has its own, configured one).

## Review findings triaged (C3.8), shortstat vs main before and after: 8 files, +311 -54 both
- plan r1: OSError breadth (a, fixed in the owner), body facts (a, texts), arms (a, tests): no new branch in code.
- patch r1: extra intermediate failure (a, fixed in the owner: "" instead of AttributeError; fold into ben's commit rejected).
- patch r2: pre-existing four failures (c, out of scope, disclosed, with ben), live result of the final build (done).
- patch r3 and shape r1: clean / ship.

## Lab log (R4.4 overlay of p855, boot_ids e417d7d5 for runs 1-2, 5f18e76c for runs 3-4)
- Property checks: stock no property; PR head "pv" (fixed); final build "pv" (kernel). A first pv-rev2 check overlapped the
  end of session prhead-d (my wait loop exited early); it is void, and so are prhead-d's checks after 11:22:35. The check
  was rerun alone at 11:25.
- Run 1 (intermediate build c728c369 vs PR head): rev-a, rev-b slow (qvm-block ls 889, 1190 ms; block.Available 177, 212);
  PR head fast (302, 374). rev-a followed the USB hot-plug, rev-b followed f4's first crash and restart.
- Run 2 (final build vs PR head): all fast (rev2-a 317, prhead-c 311, rev2-b 313 ms). f4 crashed in rev2-b's attach loop.
- Run 3 (fresh boot, USB re-added): rev2-c 940 ms (right after the USB re-add), prhead-e 314 (f4 crashed in its attach loop),
  rev2-d 902 (right after that crash and f4's restart), prhead-f 331. Pattern: every slow session follows a disturbance,
  and my ordering always put a final-build session there. Run 4 tests it: quiet scene, PR head first, then a probe
  (f4 killed, PR head session right after its restart).
- Guest crash: Fedora 44 kernel of the test qube f4, BUG in xen_blkfront negotiate_mq() from blkback_changed(), during
  bench44's 20-cycle attach/detach loop (three times in 12 sessions).
- PVH attempts: Xen built a PVH dom0 and Linux started, init hung in virtcons_probe (QEMU virtio-serial), twice; second time
  with iommu_platform=on, Xen logged VT-d DMA faults for 00:06.0. GRUB restored via the unencrypted /boot (qemu-nbd on my
  overlay only, nbd0, detached after).
