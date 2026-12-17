# Facts for the reply on the new QubesOS/qubes-core-admin PR (PERF855_PR on QubesOS, this PR)

## Who and why
- Reader: Ben Grande (ben-grande), who wrote #855 and asked for this PR, and Marek (marmarek), whom Ben asked us to tag.
- Ben asked (17 Dec 10:08 UTC, https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975) to open
  the PR on QubesOS, not to answer him on his fork, to answer here, and to "link and quote our comments there"; he
  asked to tag Marek on his invalidation comment. On #855 (17 Dec 10:14 UTC,
  https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899) he said "Replied there, please open the
  PR against this repo instead". This comment goes on the new PR, as one comment, quoting each of his points (one short
  quote each, the quoted line of ours where he quoted ours) with a direct answer under each.
- Write "QubesOS/qubes-core-admin#855" or "#855" (same repository here). Link his two comments by URL.

## His points and the answers (verified)

1. "in the cases that you are dropping my changes, it is fine to not have a revert commit, when you create the PR to
   QubesOS repo, don't include my commits that you revert."
   Answer: the PR has his "Cache libvirt device nodes" and "Cache PCI devices", rebased onto main, and leaves out
   "EXPERIMENTAL Filter block devices to avoid XMLDesc" and "Cache block devices". The rebase was needed (main changed
   pci.py, and the EXPERIMENTAL commit sat between his two PCI commits); it resolved one conflict in "Cache PCI devices"
   (main's listDevices("pci") loop and its UnknownDevice branch); otherwise his diffs are unchanged. The new ids carry
   no signature, and I don't sign commits I didn't write. Also: at "Cache PCI devices" four existing PCI unit tests fail
   until our next commit (the test framework's leak check finds the closed app's qubes kept alive by the new caches,
   and test_001's qube in the default mode is skipped by the PVH check).
   Question to him (one): do you want to re-sign your two commits as they are, or fold our PCI fix commit into "Cache
   PCI devices" when you do? The PR is opened as a draft until then. The PR allows edits from maintainers.

2. Quoted ours: "Listing dom0's PCI attachments raises AttributeError because the PVH check reads virt_mode, which dom0
   lacks." His reply: "Add that property to AdminVM."
   Answer: done, first commit, read-only, value "pv" (dom0 runs PV: xl list -l 0 shows "type": "pv" on R4.4).
   But our PCI commit drops the PVH check itself: virt_mode is the configured mode, not the one the qube runs in.
   Unassigning the last required PCI device from a running qube can switch its default to PVH while the device stays
   attached, and the listing then skipped the device. With the cache, the check saved one XML read per qube start.
   So nothing in this PR reads dom0's virt_mode any more; I kept the property since you asked for it.

3. Quoted ours: "Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor
   device-removed events." His reply: "Ok, then we can only rely on the handling of the PCI extension to invalidate the
   cache. If you dropped changes due to that, please restore, given that there qubes events of attaching or detaching
   devices can be used for updating/invalidating the cache, including recreating the cache on qubesd restart. The
   libvirt/xen event was just to handle actions outside of qubesd, but we will have to consider that unsupported. It
   is also not supported by other device extensions, so for me, it is fine. Tag Marek on this comment once you reply
   to this on QubesOS repo."
   Answer: his PCI caches are back. A running qube's attached list is dropped on device-attach:pci, device-detach:pci
   and domain-shutdown, and the next listing reads it from libvirt again; that also covers Marek's case on #819
   (https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500: assignment changed while the qube was
   halted). After a qubesd restart the caches start empty and the first listing fills them (checked: qvm-pci ls
   identical before a qubesd restart and in the first and second listing after it). Lists are cached only when
   complete. dom0's device list with its node data stays for the life of qubesd (PCI hotplug unsupported, as his commit
   says). Changes made with virsh or xl don't invalidate the cache.
   Then: "@marmarek, Ben is fine with treating changes made outside qubesd as unsupported here, as in the other device
   extensions. Are you?" (tag Marek, a direct question).

4. Quoted ours: "Dropping the block attachment caches and the blockStats probe restores the original handlers and
   find_unused_frontend. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check." His
   reply: "About the virt_mode check, see above."
   Answer: covered in 2 and 3; the block caches and the probe stay out. A block listing takes one attachment map from
   the existing get_device_attachments() pass (one domain XML per running qube) and shares it among the listed
   devices, so nothing is kept between listings. Question (one): do you want the block extension to cache attachments
   between listings too? Cost of the pass it would save: BLOCK_PASS_COST (in-process, 8 running qubes).

5. Quoted ours: "Each PCIDevice stores only its node XML string ... A single pass reads each running qube's XML once per
   listing." His reply: "There were some commit messages that said the time saving would be small, and some other
   messages that said that it was tried on R4.3. When you open the PR in QubesOS repo, include the time difference of
   qvm-pci ls and the same for block devices (generate block devices that are owned by different USB devices,
   something like 50 block devices), before and after the PR, against R4.4, and always do against R4.4. Include the
   benchmark in a table in the PR description."
   Answer: the table is in the PR description (Testing and verification): R4.4, 50 block devices on 50 separate USB
   devices in sys-usb, 23 PCI devices; qvm-block ls BLOCK_BEFORE -> BLOCK_AFTER, qvm-pci ls PCI_BEFORE -> PCI_AFTER
   (median of 40 timed runs per arm, nested R4.4 lab). The commit messages no longer carry numbers or R4.3 runs.
   Method and all samples: PROOF_URL.

6. On #855: "study why does a qubesd restart takes so long, benchmark and open a PR that can help speed up qubesd
   startup. ... check if VM classes __lt__ is slow and how to fix it"
   Answer: a separate PR, as you asked (one sentence; no promise of a date).

## Disclosure (last line, one sentence in parentheses form for a comment)
Written with AI assistance (MODELS_FOR_COMMENT).
