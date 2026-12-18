# Facts for a reply in a review thread of QubesOS/qubes-core-admin#1047

Thread: ben-grande's inline comment r4976157355 (18 Dec 10:30 UTC) on `default="pv",` of the `virt_mode` property that
commit "vm/adminvm: add the virt_mode property" adds to AdminVM:
> Can you query dynamically via other means? So this updates automatically once dom0 can become pvh.

What changed (the revision is pushed before this reply goes out):
- `virt_mode` of AdminVM is now computed on each access (a stateless property, still read-only): it returns what the
  kernel reports in `/sys/hypervisor/guest_type`, lowercased, so "pv" today and "pvh" on a PVH dom0.
- libvirt can't give it: its Xen driver describes Domain-0 with a fixed OS type (`virsh dumpxml 0` shows
  `<type>linux</type>` on R4.4). Xen's domain info only has an HVM flag, which HVM and PVH share.
- If the file can't be read (not running on Xen), the value is an empty string instead of an error.
- The tests are in their own commit, "tests: cover the virt_mode of dom0" (PV and PVH mocked).
- On the R4.4 lab with the PV dom0, `qvm-prefs dom0 virt_mode` prints "pv".
- No live PVH result: booted with Xen's `dom0=pvh`, the nested lab's dom0 hangs while probing QEMU's virtio serial device, before the disk unlock (twice, also with the virtio devices behind the emulated IOMMU). PVH is covered by the unit test only, which mocks the file.
- Proof page with the runs: PROOF_URL

Disclosure, last line, this exact form: Written with AI assistance (reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra; the change it reports written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra).
Keep it short: the answer first, at most three or four short sentences, no recap of the review.