# XV-SW02 variants

The similar-code search below covers 35 leads of the Xen per-file review whose verifiers left no record of one. For each lead I ran `xenidx.py similar` on the function of the lead, with 11 results, so 10 besides the lead itself. Two `query` runs describe its pattern, with 10 results each, on the same tree. I read every hit in the code. Where a grep could cover the pattern more completely than the index, I ran one too. SWEEP.tsv has one row per lead with the three commands, HITS.md has what each hit showed, and runs/ holds the raw output.

Six locations are new. Three are code-notes, two are duplicates of the lead they were found under, and one is refuted. None needs a lab test. Locations that turned out to be leads or variants already are listed in SUMMARY.md, not here. Line numbers are r43 unless a tree is named.

## LEAD V-SW02-01 | xen/arch/x86/hvm/mtrr.c:586 | hvm_set_mem_pinned_cacheattr() bounds gfn_start and gfn_end with >> paddr_bits, a byte-address width, so frame numbers 4096 times too large pass the check

VERDICT V-SW02-01: code-note

I found this with a grep for every `maxphysaddr` and `paddr_bits` use in r43 while checking similar code for X43-0020-06. `hvm_set_mem_pinned_cacheattr()` (r43 hvm/mtrr.c:576-686) rejects a range with `(gfn_start | gfn_end) >> paddr_bits` (586). Both values are frame numbers, so the check should shift by `paddr_bits - PAGE_SHIFT`, as `get_upper_mfn_bound()` (mm.c:6694), the MTRR code (cpu/mtrr/main.c:330) and the domctl memory-mapping check (common/domctl.c:429) do. As written it accepts frame numbers up to 2^paddr_bits - 1. r44 has the same line (mtrr.c:591).

Reach: the only caller is `XEN_DMOP_pin_memory_cacheattr` (dm.c:589-603 in r43, 605 in r44), which a device model may call on its own HVM target (`XSM_DM_PRIV`). That is dom0 or the target's stub domain, which may be compromised by its HVM.

Effect: an out-of-range entry is stored in the target's list of pinned ranges (at most 64, mtrr.c:661). The list is only searched by `hvm_get_mem_pinned_cacheattr()` (mtrr.c:539-569) for frames the p2m of the target maps, and those are below the real limit. So the entry changes nothing that a valid range covering the same mapped frames wouldn't, and the effect stays with the stub domain's own target. code-note.

Earlier reports: none. Lane records name this function only for its cache flush, dying targets and the 64-range limit (XF44-0041, XF44-0117, XF44-0179, XF44-0204, XV-013), not for this bound.

Newer code: the same line in dev-qubes (mtrr.c:591 at 119f9b8f47).

## LEAD V-SW02-02 | xen/arch/x86/mm.c:3113 | _get_page_type() clears PGT_non_coherent with a plain read-modify-write in the same block as the plain |= PGT_validated of X43-0040-05

VERDICT V-SW02-02: refuted

Found with a grep for every `type_info` update in r43 while checking similar code for X43-0038-01. In `_get_page_type()` (r43 mm.c:2896-3148), the cache-flush block clears the bit with `page->u.inuse.type_info &= ~PGT_non_coherent;` (3113), a plain load and store like the `|= PGT_validated` at 3123 that X43-0040-05 and X44-0111-01 describe. A locked `set_bit(_PGT_non_coherent)` from `get_page_from_l1e()` (1029-1031) landing between them would be lost the same way.

Why refuted: the block runs only when the new type is not `PGT_writable_page` (3106). `get_page_from_l1e()` sets the bit without a type reference only for a page of an HVM or PVH domain (1006-1007, 1029-1031). Such a page only ever gets a non-writable type as `PGT_shared_page`, which needs `CONFIG_MEM_SHARING`. Both trees leave it off (`xen/.config:40`). For a page of a PV domain the writable mapping holds a writable type reference (1008), so no type change can run at the same time. So no value under the Qubes configuration reaches a race at 3113.

For a fix of X44-0111-01: a fix that makes the updates in `_get_page_type()` atomic should cover 3113 as well. One that stops `get_page_from_l1e()` from setting the bit without a type reference covers both lines.

Newer code: the same line in r44 (mm.c:3112) and in dev-qubes (mm.c:3126 at 119f9b8f47).

## LEAD V-SW02-03 | tools/libs/light/libxl_device.c:1706 | add_device() raises pvqemu_refcnt before the QEMU backend spawn succeeds, and the spawn-failure callback never lowers it

VERDICT V-SW02-03: duplicate X43-0066-04

The add-side mirror of X43-0066-04, which XF43-0066 already names in that lead's Variants line (FINDINGS.md:182) but which has no entry of its own. In xl devd's `add_device()` (r43 libxl_device.c:1674-1724), the first qdisk or 9pfs device of a guest starts `libxl__spawn_qemu_xenpv_backend()` (1704) and then raises `dguest->pvqemu_refcnt` unconditionally (1706). The spawn result arrives in `qemu_xenpv_spawn_outcome()` (1575-1584), which only logs and frees the nested ao, so after a failed spawn the count says a QEMU backend runs when none does. Later qdisk or 9pfs devices of that guest then skip the spawn (1698), and the last removal calls `libxl__destroy_qemu_xenpv_backend()` for a QEMU that isn't there, which is where X43-0066-04 starts. r44 has the same lines (1685 and 1687).

Same root cause as X43-0066-04: xl devd changes `pvqemu_refcnt` before it knows whether the spawn or destroy worked, and neither failure path restores it. One fix, adjusting the count only on success, covers both sides. Reach is the same: dom0 chooses the backend kind, and Qubes driver domains use neither qdisk nor 9pfs (XV-023 X44-0218-04: code-note).

Newer code: unchanged in dev-qubes (libxl_device.c:1687 at 119f9b8f47).

## LEAD V-SW02-04 | tools/libs/light/libxl_pci.c:256 | libxl__device_pci_remove_xenstore() passes a dev-%d xenstore read to sscanf() without checking that it exists or that the parse matched

VERDICT V-SW02-04: code-note

Found with a grep for every `sscanf()` in the r43 libxl whose return value isn't checked, while checking similar code for X43-0067-02. There are three: the lead (libxl_disk.c:55), `libxl__device_pci_from_xs_be()` (libxl_pci.c:2515, already lead X44-0241-08), and this one. `libxl__device_pci_remove_xenstore()` (r43 libxl_pci.c:226-350) loops over the backend's `num_devs` entries, reads each `dev-%d` with `libxl__xs_read()` and passes the result to `sscanf(xsdev, PCI_BDF, ...)` (255-256) with no NULL check and no check of the match count. A missing node is a NULL dereference in the libxl user. Unlike the lead, the outputs are initialised to 0 (254), so a malformed value only fails to match.

Reach: the nodes are under the PCI backend directory, which libxl creates owned by dom0 with read-only access for the frontend domain (`libxl__create_pci_backend()`, 107-114). So only dom0 can make one missing or malformed, for example a concurrent removal between reading `num_devs` and the loop, the race X44-0241-08 describes for the sibling function.

Effect: a crash of the toolstack process doing the PCI detach (libvirtd under Qubes), no memory corruption, and only on a dom0-side inconsistency. code-note. The same line is in r44 (260) and dev-qubes (260). Earlier reports: none for this line. The existing leads on this function, X43-0079-02 and X44-0240-03, are about the frontend's state handling.

## LEAD V-SW02-05 | tools/libs/light/libxl_aoutils.c:512 | libxl__openptys() tests libxl__ev_child_inuse() on a child that nothing initialised, so a socketpair() or fork() failure returns 0 and the bootloader waits forever for a callback

VERDICT V-SW02-05: code-note

The same trap as X43-0067-04, with a child watcher instead of a xenstore watch. A libxl event object whose "unregistered" value isn't zero is used without its `_init` call, and zeroed memory reads as registered. Found while checking the init calls of every `libxl__ev_xswatch`, `libxl__ev_fd` and `libxl__ev_child` registration in the r43 libxl for X43-0067-04. The openpty state holds a child watcher that its comment calls private to the implementation (libxl_internal.h:3690-3700). But `libxl__openptys()` (libxl_aoutils.c:428-521) never initialises it. Its only caller's setup, `libxl__bootloader_init()` (libxl_bootloader.c:291-306), sets only the ao pointer of that state. The bootloader state sits in the zero-allocated domain-create state, so `child.pid` is 0. `libxl__ev_child_inuse()` is `pid >= 0` (libxl_internal.h:1266).

Say `socketpair()` fails (463), or `fork()` fails (465-469), a path on which `libxl__ev_child_fork()` leaves the pid unset. The `out` label then sees the child as in use (512), records the error and returns 0, "we will get a callback when the child dies". No child exists, so the callback never comes. This breaks the documented contract that a non-zero return means no callback and everything cleaned up (libxl_internal.h:3677-3684): the PV bootloader, and with it the domain creation, waits forever instead of failing.

Reach: only the dom0 PV bootloader (pygrub) calls `libxl__openptys()` (libxl_bootloader.c:539). Qubes doesn't use it (XF44-0213's ledger rates the function unreachable under Qubes defaults), and the trigger is a dom0-local descriptor or process limit, not guest data. code-note. r44 has the same code (libxl_aoutils.c:512, libxl_bootloader.c:296). Earlier reports: none. XF44-0213's ledger row says the error paths clean up, without the init.

Newer code: unchanged in dev-qubes (libxl_aoutils.c:512, libxl_bootloader.c:296 at 119f9b8f47).

## LEAD V-SW02-06 | tools/vchan/vchan-socket-proxy.c:289 | discard_buffers() exits the dom0 proxy with exit(1) when a read on the vchan the stub domain closed returns -1

VERDICT V-SW02-06: duplicate X43-0082-06

Another `exit(1)` on a per-connection vchan error, in a helper the lead doesn't name. Found with a grep for every `exit()` in the proxy while checking similar code for X43-0082-06. When `data_loop()` sees that the stub domain marked the vchan closed (vchan-socket-proxy.c:329-339), it calls `discard_buffers()` (280-292). That function reads while `libxenvchan_data_ready()` reports data, and calls `exit(1)` if `libxenvchan_read()` returns -1 (287-289). `libxenvchan_read()` (io.c:330-345) returns -1 on a closed vchan only when `ctrl->blocking` is non-zero and less data is queued than requested, and the proxy never sets `blocking` (X43-0082-04). So with that field left non-zero, a stub domain can end the dom0 client proxy by closing the vchan with a little data queued. QMP for that HVM is then gone, the same outcome as the exits in `vchan_wr()` and `socket_wr()` that the lead describes. With `blocking` zero, the loop is X43-0082-01's drain loop instead.

Same root cause as X43-0082-06: the proxy treats a per-connection vchan error as fatal for the whole process. A fix that closes only the connection on these errors has to cover this site too. r44 has the same code (338, 289). Reach and effect as for the lead: only the HVM's own QMP channel is affected (XV-035: code-note).

Newer code: unchanged in dev-qubes (vchan-socket-proxy.c:288-289 at 119f9b8f47).

Written with AI assistance: Claude Opus 5.5 ran the searches, read every hit in the code and wrote these notes, and no person checked them by hand.
