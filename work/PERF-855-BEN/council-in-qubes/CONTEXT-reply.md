# Context for the texts: maintainers' words, verbatim

## ben-grande on ben-grande/qubes-core-admin#1 (17 Dec 10:08 UTC, issuecomment 7802448975)

I am going to reply to this PR on my repository, but note that it is preferable to open it against QubesOS repository, even if just testing, for more eyes to see. Don't respond to me on this repo, respond on the new PR you will create on QubesOS repo, and link and quote our comments there.

Also, in the cases that you are dropping my changes, it is fine to not have a revert commit, when you create the PR to QubesOS repo, don't include my commits that you revert.

> Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads `virt_mode`, which dom0 lacks.

Add that property to AdminVM.

> Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor device-removed events.

Ok, then we can only rely on the handling of the PCI extension to invalidate the cache. If you dropped changes due to that, please restore, given that there qubes events of attaching or detaching devices can be used for updating/invalidating the cache, including recreating the cache on qubesd restart. The libvirt/xen event was just to handle actions outside of qubesd, but we will have to consider that unsupported. It is also not supported by other device extensions, so for me, it is fine. Tag Marek on this comment once you reply to this on QubesOS repo.

> Dropping the block attachment caches and the `blockStats` probe restores the original handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check.

About the `virt_mode` check, see above.


> Each `PCIDevice` stores only its node XML string and reads it once per listing instead of twice. Each block listing builds one `get_device_attachments()` map and discards it afterward, so it needs no invalidation. Domain XML isn't cached. On main, each device scans running qubes for its frontend. A single pass reads each running qube's XML once per listing.

There were some commit messages that said the time saving would be small, and some other messages that said that it was tried on R4.3. When you open the PR in QubesOS repo, include the time difference of `qvm-pci ls` and the same for block devices (generate block devices that are owned by different USB devices, something like 50 block devices), before and after the PR, against R4.4, and always do against R4.4. Include the benchmark in a table in the PR description. It is also fine to include benchmark of individual functions/event handlers.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-16T18:31:12Z, issuecomment 7781453270)

After https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65 finishes, see the events to invalidate the cache.

@faycalbaklouti this PR halted because of my availability and priority. It also isn't finished, and requires unit and integ tests. I also am not completely satisfied with the implementation, I don't like caching the libvirt XMLDesc at all. Do you have proposals for the implementation side? See "TODO" in comments, see commit messages. If you make modifications that reuse my commits, please make separate commits and don't squash with mine (at least at this initial stage), so we can see what differs.

The goal is speeding things up. Provide benchmarks and the method used to benchmark.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-16T21:53:23Z, issuecomment 7786986180)

Link the PR here once it is done.

## ben-grande on QubesOS/qubes-core-admin#855 (2026-12-17T10:14:08Z, issuecomment 7802603899)

Replied there, please open the PR against this repo instead, with the instructions given on https://github.com/ben-grande/qubes-core-admin/pull/1.

> qubesd load 	312 XML reads 	26 reads

Related to qubesd restart, but unspecific to this PR, study why does a qubesd restart takes so long, benchmark and open a PR that can help speed up qubesd startup. There are also other points of speed improvements on qubesd, please check if VM classes `__lt__` is slow and how to fix it, this is noticeable when looping `app.domains`.

## marmarek review comment on QubesOS/qubes-core-admin#819 (2026-07-07T15:25:06Z, r3537672500, qubes/ext/pci.py)

This cache will fail by not noticing assign/unassign when VM is not running. Specifically:
1. Assign a device to a VM (or for example take sys-usb with USB controller assigned)
2. Start it, and do `qvm-pci ls` to cache attached devices.
3. Shutdown it
4. Unassign device
5. Start it again

Now the cache has outdated info. The same probably works the other way (with assign in step 4).

## marmarek review comment on QubesOS/qubes-core-admin#819 (2026-07-07T15:26:42Z, r3537683559, qubes/ext/block.py)

Similar comment to PCI - check if the cache is handled properly across restarting a VM with "required" assignments.



# Facts for the reply on the new QubesOS/qubes-core-admin PR (posted on that PR, as its first comment)

## Who and why
- Readers: Ben Grande (ben-grande), who wrote #855 and asked for this PR, and Marek (marmarek), whom Ben asked to tag.
- Ben asked (17 Dec 10:08 UTC, https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975) to open
  the PR on QubesOS, not to answer him on his fork, to answer on the new PR, to "link and quote our comments there", and
  to tag Marek on his invalidation comment. On #855 (17 Dec 10:14 UTC,
  https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899) he wrote "Replied there, please open
  the PR against this repo instead".
- One comment: each of his points quoted (one short quote each; where he quoted us, our quoted line and his answer),
  a direct answer under each, his two comments linked by URL. "#855" is fine here (same repository).

## His points and the answers (verified)

1. His words: "in the cases that you are dropping my changes, it is fine to not have a revert commit, when you create
   the PR to QubesOS repo, don't include my commits that you revert."
   Answer: the PR has his "Cache libvirt device nodes" and "Cache PCI devices", rebased onto main, and leaves out
   "EXPERIMENTAL Filter block devices to avoid XMLDesc" and "Cache block devices". The rebase was needed: main changed
   pci.py, and the EXPERIMENTAL commit sat between his two PCI commits. One conflict, in "Cache PCI devices" (main's
   `listDevices("pci")` loop and its `UnknownDevice` branch), was resolved; otherwise his diffs are unchanged. The new
   ids carry no signature, and I don't sign commits I didn't write. At "Cache PCI devices" four existing PCI unit tests
   fail until our next commit (the test framework's leak check finds a closed app's qubes kept alive by the new caches,
   and the PVH check hides test_001's qube, which has the default mode).
   Question (one): do you want to re-sign your two commits as they are, or fold our PCI fix into "Cache PCI devices"
   when you re-sign it? The PR is a draft until then, and it allows edits from maintainers.

2. Our line he quoted: "Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads `virt_mode`,
   which dom0 lacks." His answer: "Add that property to AdminVM."
   Answer: done in the first commit: read-only, value "pv" (dom0 runs PV; `xl list -l 0` shows "type": "pv" on R4.4).
   But our PCI commit drops the PVH check itself, because `virt_mode` is the configured mode, not the one the qube runs
   in: its default is "hvm" only while a PCI device is assigned. Unassigning a required device from a running qube is
   what qubesd asks for before a detach ("You need to unassign device first"); after it the default reads "pvh" while
   the device is still attached. Checked on R4.4: with only his commits, `qvm-pci ls` of the qube is then empty while the
   qube still has the device, and `qvm-pci detach` fails with "pci device 00_08.0 not attached"; on main and with this
   PR the device stays listed and the detach is accepted.
   With the cache the check saved one XML read per qube start, so nothing in this PR reads dom0's `virt_mode` any
   more; the property stays because he asked for it.

3. Our line he quoted: "Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added
   nor device-removed events." His answer: "Ok, then we can only rely on the handling of the PCI extension to
   invalidate the cache. If you dropped changes due to that, please restore, given that there qubes events of
   attaching or detaching devices can be used for updating/invalidating the cache, including recreating the cache on
   qubesd restart. The libvirt/xen event was just to handle actions outside of qubesd, but we will have to consider
   that unsupported. It is also not supported by other device extensions, so for me, it is fine. Tag Marek on this
   comment once you reply to this on QubesOS repo."
   Answer: his PCI caches are back. A running qube's attached list is dropped on device-attach:pci, device-detach:pci
   and domain-shutdown, and the next listing reads it from libvirt; that also covers Marek's case on #819
   (https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500: an assignment changed while the qube
   was halted). After a qubesd restart the caches start empty and the first listing fills them (checked on R4.4:
   qvm-pci ls identical before a qubesd restart and in the first and second listing after it). Lists are cached only
   when complete. dom0's device list with its node data stays for the life of qubesd (PCI hotplug unsupported, as his
   commit says). Changes made with virsh or xl don't invalidate the cache.
   Then, tagging Marek with a direct question: "@marmarek, Ben is fine with treating changes made outside qubesd as
   unsupported here, as in the other device extensions. Are you?"

4. Our line he quoted: "Dropping the block attachment caches and the `blockStats` probe restores the original handlers
   and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check."
   His answer: "About the `virt_mode` check, see above."
   Answer: covered in 2 and 3. The block caches and the probe stay out: a block listing takes one attachment map from
   the existing `get_device_attachments()` pass (one domain XML per running qube) and shares it among the listed
   devices, so nothing is kept between listings. That pass is what a block cache between listings would save: about
   4 ms per listing here (one `get_device_attachments()` pass, 9 domain XML reads, in-process), out of 59 ms for the
   `admin.vm.device.block.Available` call of sys-usb with this PR.
   Question (one): do you want the block extension to cache attachments between listings too?

5. Our line he quoted: "Each `PCIDevice` stores only its node XML string and reads it once per listing instead of
   twice. ... A single pass reads each running qube's XML once per listing." His answer: "There were some commit
   messages that said the time saving would be small, and some other messages that said that it was tried on R4.3. When
   you open the PR in QubesOS repo, include the time difference of `qvm-pci ls` and the same for block devices
   (generate block devices that are owned by different USB devices, something like 50 block devices), before and after
   the PR, against R4.4, and always do against R4.4. Include the benchmark in a table in the PR description."
   Answer: the table is in the PR description, under Testing and verification: R4.4, 50 block devices on 50 separate
   USB devices in sys-usb, 23 PCI devices: `qvm-block ls` 1326 ms -> 383 ms and `qvm-pci ls` 946 ms -> 734 ms (medians of
   40 runs per arm on a nested R4.4 system; on hardware the times can differ). The commit messages no longer carry numbers or R4.3 runs.
   Method and every sample: PROOF_URL.

6. On #855: "study why does a qubesd restart takes so long, benchmark and open a PR that can help speed up qubesd
   startup. ... please check if VM classes `__lt__` is slow and how to fix it"
   Answer: one sentence: that is separate work, as he asked, and not in this PR (no promise of a date or of a result).

## Disclosure (last line, the parenthesised form for a comment)
Written with AI assistance (code by Claude Opus 5.5 and Claude Fable 5.1, reviewed by GPT 6.3 Astra; this reply
drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).
(Write this line exactly; the reviewer named for the cut is checked against the council record afterwards.)
