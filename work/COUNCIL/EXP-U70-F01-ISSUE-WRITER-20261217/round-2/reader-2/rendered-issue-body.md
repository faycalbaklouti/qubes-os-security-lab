### Qubes OS release

None. Introduced by commit 625da9654a88 ("xen/privcmd: fix ioeventfd crash under PV domain") on the `qubes-dev` branch of QubesOS/linux-next.

### Brief summary

A compromised qube can get its MMIO requests written into a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it. No released Qubes OS kernel has this code, and qubes-vhost-frontend, which would serve such devices from dom0, isn't used in Qubes yet.

The requests reach dom0 RAM only if Xen gives the ioreq page of the qube a frame whose number matches a dom0 RAM page, and the qube doesn't choose that frame. Two independent runs confirmed this, but neither showed the qube controlling dom0 or reading dom0 data.

### Steps to reproduce

1. Boot Xen with a PV dom0 that runs the qubes-dev kernel built with `CONFIG_XEN_PRIVCMD_EVENTFD=y`.
2. Start a paused qube that uses up the free memory of Xen (256 MiB in the tests), then start a PVH qube.
3. In dom0, create an ioreq server for the PVH qube, map its ioreq page through privcmd and add an ioeventfd, as qubes-vhost-frontend does (test program `pvioreq.c` on the [proof page](<PROOF_URL>)).
4. Check whether the dom0 page whose number equals the ioreq frame still maps its own frame (test module `pvremap_probe.c`).
5. Destroy the ioreq server, run `xl destroy` on the PVH qube, then run `xl list`.

### Expected behavior

Every dom0 RAM page stays mapped to its own frame, and the PVH qube is gone after `xl destroy`.

### Actual behavior

Dom0 RAM page 0x1b02ef maps the ioreq page (frame 0x1b02ef) instead of its own frame 0x16766b, and the mapping stays after `xl destroy`. The qube stays in `xl list` as a dying `(null)` domain. Dom0 writes to that page go into the ioreq page, so a dom0 process that gets the page receives it uncleared. In another boot, the aliased dom0 page held the qube's last MMIO request address.

### Additional information

- Cause: in a PV domain, `privcmd_ioctl_mmap_resource()` stores the machine frame of the ioreq page in `vma->vm_pgoff` ([line 836](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L836)). `alloc_ioreq()` maps that frame at the direct-map address of the dom0 page with the same number ([lines 1286-1301](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1286-L1301)). `ioreq_free()` never removes that mapping ([lines 1227-1240](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1227-L1240)).
- The same store changes the file offset of a VMA that is already in the interval tree of `/dev/xen/privcmd`. Only the second run checked the tree. It found an ordering error in one extra unmodified boot and a stale end offset in all three compared boots, including the prototype.
- The prototype on the proof page maps the ioreq page at a page from `xen_alloc_unpopulated_pages()` and unmaps it in `ioreq_free()`. It fixed the alias, the uncleared page and the dying domain in both runs. It still stores the frame in `vm_pgoff`, so it doesn't fix the tree, and keeping the frame out of that field is untested.
- Code inspection only: `alloc_ioreq()` reads the VMA after it drops the mmap lock ([line 1275](https://github.com/QubesOS/linux-next/blob/3d13cb0c61f3a1385a5c422e296887a648d35c62/drivers/xen/privcmd.c#L1275)). The prototype reads it before.
- The [version sent upstream in July](https://lore.kernel.org/all/20260708082934.16038-1-val@invisiblethingslab.com/) maps the page the same way. It was [dropped from xen-tip](https://lore.kernel.org/all/<email>/) in August and isn't in mainline Linux, so the next upstream version needs the fix too.
- Related to #8552.

[collapsed: Testing and verification]

[collapsed: Unmodified development kernel]

[collapsed: With the prototype]

Written with AI assistance: Claude Opus 5.5 found the bug and wrote the prototype and this text, Gemini 4 Neon and Carbon retested the bug and the prototype, GPT 6.3 Astra reviewed the text, and no step was checked by hand.
