# Context for the plan: maintainers' words, verbatim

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

## About this series (tree f549f1bb2378822e6e0ea96c03dd221abeab7a37, head 62ffa62e)

Patches 0003 and 0004 are Ben Grande's own commits from #855, rebased onto main (his EXPERIMENTAL and "Cache block
devices" commits left out, as he asked); only the conflict with main's listDevices("pci") loop and UnknownDevice branch
was resolved in 0004, and they are not ours to change (he asked for separate commits). Our commits are 0001, 0002 and
0005-0011. Since the patch round: the PVH check of 0004 is dropped in 0005 (configured vs running mode), 0005 restores
main's live frontend_domain, the reuse check extends test_000 instead of a fourth copy of its mock setup, and the new
integration test no longer uses the helper with the chained comparison.

Unit results (CI container): device and adminvm modules pass at every commit of ours; at 0004 four existing PCI tests
fail the framework's leak check (his caches keep a closed app's qubes alive), fixed by 0005. black on the whole qubes/
tree clean, pylint 10.00/10 on the touched modules, mypy the same 3 errors as main.

The shape check output is attached (shape-check.txt).
