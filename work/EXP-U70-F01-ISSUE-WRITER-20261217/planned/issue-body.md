### Qubes OS release

None. Introduced by commit 625da9654a88 ("xen/privcmd: fix ioeventfd crash under PV domain") on the `qubes-dev` branch of QubesOS/linux-next.

### Brief summary

A compromised qube can get its MMIO requests written into a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it. No released Qubes OS kernel has this code, and qubes-vhost-frontend, which would serve such devices from dom0, isn't used in Qubes yet.

The requests reach dom0 RAM only if Xen gives the ioreq page of the qube a frame whose number matches a dom0 RAM page, and the qube doesn't choose that frame. Two independent runs confirmed this, but neither showed the qube controlling dom0 or reading dom0 data.

### Steps to reproduce

1. Boot Xen with a PV dom0 that runs the qubes-dev kernel built with `CONFIG_XEN_PRIVCMD_EVENTFD=y`.
2. Start a paused qube that uses up the free memory of Xen (256 MiB in the tests), then start a PVH qube.
3. In dom0, create an ioreq server for the PVH qube, map its ioreq page through privcmd and add an ioeventfd, as qubes-vhost-frontend does (test program `pvioreq.c` on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71ec1e6c9a33073d68c4eee083aaa43aad9be83c/proofs/QubesOS__linux-next__privcmd-pv-ioreq-alias-combined/README.md)).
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

<details><summary><strong>Testing and verification</strong></summary>

Each independent run used its own kernel build, test programs and fresh system. Both used Xen 4.19.6-9 from the R4.3 security-testing repository in a KVM virtual machine with 8 GiB of memory and KSM off, with a 6 GiB PV dom0 and PVH qubes. The kernel was `qubes-dev` at 3d13cb0c61f3. Each run used fresh boots: unmodified, with the prototype, then unmodified again.

Both runs matched on pages and results in all three cases. Notifications differed: in the second run, neither unmodified case received any of the qube's three `QUEUE_NOTIFY` kicks. The cause is unknown. The alias, the uncleared page and the dying domain showed regardless.

 Neither the real frontend nor qubes-virtgpu-host ran. Both runs used KVM. Full logs, the test programs and the prototype are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/71ec1e6c9a33073d68c4eee083aaa43aad9be83c/proofs/QubesOS__linux-next__privcmd-pv-ioreq-alias-combined/README.md).

</details>

<details><summary>Unmodified development kernel</summary>

```
--- scan after deassign and ioreq server destroy
MISMATCH pfn=0x1b02ef va=0xffff8881b02ef000 pte_mfn=0x1b02ef p2m_mfn=0x16766b flags=0x100000000000000(node=0|zone=2) refcount=0 slab=0 buddy=0 reserved=0 marker_at=3200 first_words=0000000000000000 ffffffffffffffff 0000000400000000 0800000000000003
present=1572538 mismatches=1
--- xl list after xl destroy
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  6144     2     r-----      21.1
(null)                                       2     0     2     --p--d     193.9
```

A dom0 process gets the aliased page:

```
[  144.344138] pvremap_pfn: pfn=0x1b02ef va=0xffff8881b02ef000 kpte_present=1 kpte_mfn=0x1b02ef p2m=0x16766b pfn_valid=1 marker_at=3200
GOT_TARGET_PFN 0x1b02ef after 2658 MiB: a freshly faulted anonymous page; first words 4f4d30444c4f4c44 4f4d30444c4f4c44; non-zero words 511 of 511; stand-in pattern words 511
MARKER_IN_IOREQ_PAGE_NOW 0 (written 0x4b4d303755505845)
```

</details>

<details><summary>With the prototype</summary>

After the ioreq server and the qube are destroyed:

```
--- scan after deassign and ioreq server destroy
present=1572547 mismatches=0
--- xl list after xl destroy
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  6144     2     r-----      18.5
```

A dom0 process gets the page whose number equals the ioreq frame:

```
[   77.091752] pvremap_pfn: pfn=0x1b02ee va=0xffff8881b02ee000 kpte_present=1 kpte_mfn=0x16766a p2m=0x16766a pfn_valid=1 marker_at=-1
GOT_TARGET_PFN 0x1b02ee after 2658 MiB: a freshly faulted anonymous page; first words 0000000000000000 0000000000000000; non-zero words 0 of 511; stand-in pattern words 0
MARKER_IN_IOREQ_PAGE_NOW 0x4b4d303755505845 (written 0x4b4d303755505845)
```

</details>

Written with AI assistance: Claude Opus 5.5 found the bug and wrote the prototype and this text, Gemini 4 Neon and Carbon retested the bug and the prototype, GPT 6.3 Astra reviewed the text, and no step was checked by hand.
