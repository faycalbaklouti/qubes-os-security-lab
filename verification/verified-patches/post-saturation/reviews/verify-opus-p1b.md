# Review of Lane P1B patches 0012–0017 (Xen 4.19.6, Qubes R4.3)

Reviewer: `claude-opus-5-5`, defensive code-correctness and lifecycle QA.
Date: 2026-12-05. Work directory: `/srv/qubes-lab/runs/post-sat-20261204/verify-opus-p1b/` on the `aws` host.

This is a single-model review. It does **not** replace the adversarial review by Fable and Gemini that the workspace rules require. No new live dom0 test was run.

## 1. Short answer

None of the six patches breaks Xen or xenstored. The answers to the specific questions are below.

- **0012, the vIO-APIC crash fix:** correct. After `domain_crash()`, the rejected access is never handed to an ioreq server (device model) in a half-finished state. The new `!vioapic` checks are safe.
- **0013, the MSI RCU fix:** correct, including multi-vector MSI. `alloc_msi_entry(nr)` allocates **one** block with `xmalloc_array()` (not `xzalloc_array()`). Only `entry[0]` is ever linked or freed, so `call_rcu(&entry->rcu, ...)` always frees the start of the block. No interior pointer is ever passed to `xfree()`.
- **0014, the backport:** the code matches upstream `d63b2c60f7`, apart from one extra early return that is safe. The patch metadata is wrong, though: Jan Beulich's `Signed-off-by` was dropped and the author date was replaced.
- **0015, hypfs:** no memory leak on any path, and `xmalloc_array()` is fine in this hypercall context.
- **0016, MTRR save:** correct. It fixes a regression that dates back to Xen 4.12.
- **0017, xenstored:** the `clean_store_()` string handling and talloc ownership are correct. However, moving the cleanup of delayed requests into `ignore_connection()` adds a new edge case. If a ring (domain) connection had started a live update, that live update stays "pending" forever, and xenstored then holds back every new transaction. I wrote a source-bound sanitizer test that shows this, plus a 19-line follow-up fix (`patches-fixed/0018`).

**Threat-model placement for C6:** C6 does not belong in `01-in-qubes-threat-model-qsb`. It is a real guest-to-host crash, but Qubes' own XSA tracker counts crash-only (denial-of-service) bugs as "not affecting Qubes security". C6 belongs in `02-outside-threat-model-worth-fixing`. It should first be reported **privately to the Xen Project security team**: by Xen's policy it is an XSA-class bug, it is still unfixed upstream, and it affects every Xen version from 4.9 onwards, not just Qubes. Section 4 has the details.

| Patch | Finding | Verdict | What I changed in `patches-fixed/` |
|---|---|---|---|
| 0012 (C6) | `hvm_mmio_accept()` straddle and NULL vIO-APIC | Correct, no regression | Message only: `Fixes:` tags and the ioreq explanation |
| 0013 (C4) | RCU for `pdev->msi_list` | Correct, including multi-MSI | Message only: lifetime notes and the remaining `pdev` TODO |
| 0014 (C3) | Backport of `d63b2c60f7` | Code correct, metadata wrong | Message and author date restored to upstream, plus a backport note |
| 0015 (C1) | Per-call hypfs path buffer | Correct, no leaks | Message only: two overstated claims corrected |
| 0016 (C2) | `var_ranges[i]` | Correct | Message only: `Fixes: 343eb57023c7` |
| 0017 (C5) | `clean_store_()` and `ignore_connection()` | Correct, but leaves a live-update edge case | Message only: `Fixes: 549c4238b939` and an accuracy fix |
| 0018 (new) | Abort a live update owned by an ignored connection | Proposed follow-up | New patch, tested with ASan/UBSan |

In patches 0012–0017, the code diffs are byte-for-byte identical to the reviewed patches. Only the commit messages changed, and for 0014 also the author and date.

## 2. How the review was done

**Inputs, read-only:**
- `p1b-xen-rest/report.md`
- `logs/nested-c6-pre.log` and `logs/nested-c6-post.log`
- `patches/0012..0017`

I also read `patches/0010` and `SHA256SUMS.txt` read-only, only because 0017 changes code that 0010 adds. I did not read anything else in `p1b-xen-rest/`, `/srv/qubes-lab/repos` or `/srv/qubes-lab/tracker`.

**Rebuilt base tree** (`work/mk-base.sh`, log in `logs/mk-base.log`), applied in this order:
1. Upstream `RELEASE-4.19.6` (`54ee7c51`) from xenbits.
2. All 81 Qubes `vmm-xen` `v4.19.6-7` patches, in spec order. None failed.
3. The public prior-series patches from `faycalbaklouti/qubes-os-security-lab` at commit `8ce8fea`, folder `patches/verified/xen-qemu/`: 11325, 11327-02 to 11327-09, h10-02, and 11327-xenstored. I skipped 11327-01 because Qubes ships it as `0510-xsa543`.
4. P1B 0001–0010. I skipped 0011 because it only touches lz4 and needs a prior lz4 series that is not public; it touches no file that 0012–0017 change.

**The base matches the lane's files exactly.** For all ten files that 0012–0017 change, the git blob hash before and after each patch equals the `index` line in the patch. All six patches apply with `git am --whitespace=error`.

**Upstream used for comparison:**
- xenbits `staging` at `7865b576` (2026-12-04)
- `stable-4.19` at `e1ceabe1` (2026-12-03)
- upstream commit `d63b2c60f7e8`

**Evidence tiers.** These are separate kinds of evidence and are not mixed up below:
- (a) Reading the source code.
- (b) My own `-Werror` builds, plus `objdump` of the pre-fix and post-fix hypervisor.
- (c) One source-bound ASan/UBSan test that links the real xenstored objects (`tests/t18-lu-ignore`).
- (d) The lane's nested-Xen logs. I reviewed these but did not re-run them.

## 3. Findings per patch

### 3.1 Patch 0012 (C6): `hvm_mmio_accept()` and `vioapic_read()`/`vioapic_write()`

**The bug is real. Source and binary agree.**
- `hvmemul_do_io()` cuts a `rep` MMIO access only at 4 KiB page edges (`emulate.c`: `p.count = min(p.count, tail / p.size)`).
- `hvm_mmio_accept()` crashes the domain when the last byte falls outside the handler's range, but before the patch it still returned `1`.
- `hvm_process_io_intercept()` then calls the handler for every iteration.
- For the iteration at `0xfec00100`, `addr_vioapic()` returns NULL. `ASSERT(vioapic)` does nothing in a release build.
- The NULL pointer is then used: `ioregsel` sits at offset `0x18` in `struct hvm_vioapic` (8 + 4 + 4 + 8 bytes before it).

In my own release build of the pre-fix tree, `vioapic_write+0x90` is `mov %ebx,0x18(%rcx)` with `rcx = 0` whenever no vIO-APIC matches. That is exactly the faulting instruction in `nested-c6-pre.log` (line 179, address `0x18` at line 253).

The bug was introduced by `9f44b08f7d0e` ("x86/vioapic: introduce support for multiple vIO APICS", Xen 4.9). Before that commit, the out-of-range offset simply landed on the single vIO-APIC's registers. Upstream `staging`, 4.21 and 4.22 still contain it.

**Question: what happens after `domain_crash()` when the access is rejected?** I traced this in the patched tree, including prior-series patches 11325 and 11327-07:

1. `hvm_find_io_handler()` asks the remaining handlers. No other internal MMIO handler covers `0xfec000xx`. `msixtbl_range()` and `stdvga_mem_accept()` do their own checks.
2. `hvm_io_intercept()` returns `X86EMUL_UNHANDLEABLE`, so `hvmemul_do_io()` looks for an ioreq server. The vIO-APIC page has type `p2m_mmio_dm`, not `p2m_ioreq_server`.
3. **If no device model claims the whole range,** the null handler runs. Reads return all ones and writes are dropped. `vio->req.state` goes back to `STATE_IOREQ_NONE`. Nothing outside the crashing guest is touched.
4. **If a device model does claim the range,** `ioreq_send()` calls `vcpu_start_shutdown_deferral()`. `domain_shutdown(SHUTDOWN_crash)` has already cleared `defer_shutdown` for every vCPU and set `is_shutting_down`, so `vcpu_check_shutdown()` returns 0. As a result:
   - `ioreq_send()` sets `vio->suspended = true` and returns `IOREQ_STATUS_RETRY`.
   - It returns **before** writing the shared ioreq page and **before** notifying the event channel.
   - `hvmemul_do_io()` sees `vio->suspended` and resets `vio->req.state` to `STATE_IOREQ_NONE`.
   - The vCPU is already `paused_for_shutdown` and does not run again.

   So the device model never receives a half-finished request, and no stale ioreq is left behind.
5. Other callers: `hvm_mmio_internal()` (used twice in `hvm.c`) only checks single bytes, where first equals last, so it behaves exactly as before. For the hardware domain, `domain_crash()` does not return (`hwdom_shutdown()`), so nothing changes there either.

**The `!vioapic` checks:**
- On a release build, the read path sets `*pval = ~0UL` and both paths return `X86EMUL_UNHANDLEABLE`. `ASSERT_UNREACHABLE()` compiles to nothing. In my build, `vioapic_write` returns `1` (`X86EMUL_UNHANDLEABLE`) without touching memory when there is no match.
- If such an iteration were ever reached, `hvm_process_io_intercept()` would either finish the earlier iterations, or (for the first iteration) shrink the access to one iteration and forward it as "no internal handler". That is the normal path.
- After the accept-side fix these checks cannot be reached from a domU. The pattern matches upstream precedent: `7a481bfa4f6a` uses the same `if (!vioapic) { ASSERT_UNREACHABLE(); return; }`.

**Binary check (tier b).** Same Qubes Kconfig, release build:
- Pre-fix `hvm_mmio_accept.cold`: `__domain_crash` → jump to `mov $0x1,%eax`, so it returns true.
- Post-fix: `__domain_crash` → `xor %eax,%eax`, so it returns false.

**Comments on the lane's evidence:**
- The harness verdict line `[dom0-c6] PASS ... Xen hypervisor ALIVE!` also appears in the **pre-fix** log (line 245), mixed in with Xen's `Panic on CPU 1: FATAL PAGE FAULT` (lines 249–253). So that line does not tell pre-fix and post-fix apart. The real signal is whether the Xen console shows the panic: it does in the pre-fix log and does not in the post-fix log (which has `intercept.c:39`, flags `0x30106`, and no fault).
- The post-fix run powers off right after it detects the crash. The pre-fix panic appeared within that same short window, so the comparison still holds, but a longer wait before power-off would make it stronger.
- The test used a custom PVH dom0 that creates the HVM domain with raw domctls. There was no libxl, no stub-domain QEMU and no ioreq server. Before the fix, the internal handler is found before any ioreq server is looked up, so a real Qubes HVM should take the same path. After the fix, step 4 above covers the device-model case. Both statements come from reading the source; neither was tested live on Qubes.

### 3.2 Patch 0013 (C4): RCU for `pdev->msi_list` and `call_rcu()`

**Can anything use a pointer stored in `struct msi_desc` after it is freed?** `struct msi_desc` holds three pointers: `dev` (the `pci_dev`), `mask_base` (a fixmap address) and `pi_desc`.
- The RCU callback `free_msi_entry()` uses **none** of them. It only calls `xfree(container_of(...))`.
- RCU readers in `vmsi.c` only read `msi_attrib.type`, `msi_attrib.entry_nr`, `msi_attrib.guest_masked` and `irq`, all inside the read-side section:
  - `msixtbl_addr_to_desc()`, `msixtbl_read()` and `msixtbl_write()` read these fields.
  - `msixtbl_range()` and `msix_write_completion()` only test the returned pointer for NULL after unlocking.
- `msixtbl_write()` only reaches `dev`/`mask_base` through `guest_mask_msi_irq()`. It does so after checking, under `desc->lock`, that `desc->msi_desc == msi_desc`.
- `destroy_irq()` sets `desc->msi_desc = NULL` under that same lock. This happens before `msi_free_irq()` unmaps the fixmap and before `list_del_rcu()`/`call_rcu()`. So if the check passes, the descriptor and its device are still live.
- Because the memory cannot be reused until all readers have left, the pointer comparison is a reliable identity check. Before the patch, a freed descriptor could be reallocated at the same address and pass the check.

**Multi-vector MSI.** The specific concern was that `call_rcu()` might be called on an element inside the array. That cannot happen:
- `alloc_msi_entry(nr)` makes **one** `xmalloc_array(struct msi_desc, nr)` allocation, which is not zeroed. Only `entry[0].list` (and, with the patch, `entry[0].rcu`) is initialised, and only `entry[0]` is linked (`msi_capability_init()`).
- Every caller of `msi_free_irq()` passes the first element of the block:
  - `unmap_domain_pirq()` refuses secondary MSI pirqs ("trying to unmap secondary MSI pirq"), so `entry_nr == 0`.
  - `map_domain_pirq()` error paths use the descriptor returned by `pci_enable_msi()`.
  - `msi_free_irqs()` only walks list entries, and those are always first elements.
  - The ns16550 serial driver uses a single vector.
- MSI-X descriptors are separate one-element allocations. The HPET and IOMMU descriptors are embedded in other structures and are never passed to `msi_free_irq()`.
- So `container_of(&entry->rcu, ...)` is always the start of the block, and `xfree()` frees the whole block.

**Other ordering checks:**
- Xen's `rcu_read_lock()` ignores its argument and is global (`rcu_quiesce_disable()`), so `call_rcu()` really does wait for readers of `msixtbl_rcu_lock`.
- `list_add_tail_rcu()` publishes a descriptor only after all its fields are set (`smp_wmb()`).
- `list_del_rcu()` leaves `next` in place.
- `call_rcu()` can now run from inside an RCU callback (`complete_domain_destroy()` → `free_domain_pirqs()` → `unmap_domain_pirq()`). This already happens today through `free_pirq_struct()`.
- The ns16550 error path runs after `rcu_init()` (`setup.c` line 1933, before line 1960).
- `free_msi_entry` carries the required `cf_check`.

**What is still open.** The lifetime of `msixtbl_entry->pdev` itself is unchanged. Upstream already marks it with a TODO, and only dom0 can trigger it (removing a device that is still assigned). The patch does not make it worse: a freed descriptor's `next` may point at the list head inside `pdev`, but the loop only compares that address and never reads through it.

**Evidence:** model test only. No live trigger. The race window is narrow.

### 3.3 Patch 0014 (C3) compared line by line with upstream `d63b2c60f7`

**Code differences from upstream:**
1. In the removed lines, `FLUSH_CACHE_EVICT` becomes `FLUSH_CACHE`. This is just the 4.19 name.
2. An extra `if ( rc ) return rc;` before `finish:`. This is safe: on `-EBUSY`, `-ENOSPC` or `-ENOMEM` nothing in the range list changed, so no p2m recalculation or flush is needed. On deletion, `goto finish` skips both `xfree(newr)` and the new check, and `newr` has not been allocated at that point.

Everything else is identical: the `-EPERM` check sits before the allocation and before the lock, plus the `flush` handling and the `d->vcpu && d->vcpu[0]` check.

**The mitigation is only partial on 4.19.**
- 4.19's `memory_type_changed()` does not have the `creation_finished`, self-snoop or IOMMU-snoop conditions that upstream has.
- So on 4.19, the device model of an HVM with passthrough can still cause an all-CPU cache flush on every uncachable registration, for example by re-registering the same range.
- For domains without IOMMU and without `cache_flush_permitted`, skipping p2m recalculation is fine. EPT (`epte_get_entry_emt()`) and shadow paging both ignore pinned cache attributes for such domains.
- Upstream QEMU (`hw/i386/xen/xen-hvm.c`, one call site) only pins write-back (WB) memory, so the new `-EPERM` does not affect it.

**Metadata problems:**
- Jan Beulich's `Signed-off-by:` is missing.
- The author date was replaced with 2026-12-05. The upstream date is 2025-06-18.
- There is no `master commit:` line.
- `Reviewed-by: Roger Pau Monné` is attached to a patch that contains a hunk he did not review, and nothing says so.

`patches-fixed/0014` restores the upstream message, author and date, adds `master commit`/`master date`, and adds a bracketed backport note covering the 4.19 differences and the extra hunk. The code is unchanged.

### 3.4 Patch 0015 (C1): hypfs

**Leaks.** The only returns before the allocation are `-EPERM`, the version request, the new `-EINVAL` and `-ENOMEM`. Every path after `xmalloc_array()` leaves through `out:` and `xfree(path)`. Nothing keeps `path` after the call: `findentry` callbacks such as `cpupool_dir_findentry()` only parse the name, and the dynamic directory data stores an id and a template, not the string.

**Is allocating memory here safe?** Yes:
- `do_hypfs_op()` runs in ordinary hypercall context, with interrupts on and not in an interrupt handler.
- The buffer is at most 1024 bytes and is allocated before the lock is taken.
- Existing code already allocates while holding the hypfs lock (`hypfs_alloc_dyndata()` via `cpupool_dir_enter()`).

**Two commit-message claims were too strong:**
- `ulen == 0` was already rejected with `-EINVAL` by the `memchr()` check. The only problem was forming `buf - 1`, which is undefined behaviour but harmless in practice.
- The data race cannot read past the buffer. Byte 1023 of the static buffer is only ever written as a terminating NUL, so the effect is limited to looking up the wrong path.

### 3.5 Patch 0016 (C2): MTRR save

The patch is correct. The index stays in bounds:
- A domU always has `MTRR_VCNT` entries, and `hvm_load_mtrr_msr()` rejects a larger VCNT.
- For the hardware domain, VCNT equals the number of allocated entries, and the save function already rejects a VCNT above `MTRR_VCNT`.

The bug was introduced in Xen 4.12 by `343eb57023c7` ("x86/hvm: introduce hvm_save_mtrr_msr_one()"). The older per-domain code indexed the array correctly. Upstream `staging` still has the bug.

### 3.6 Patch 0017 (C5): xenstored

**Part 1, `clean_store_()`.**
- `name = talloc_strdup(NULL, key)` is a separate top-level allocation, and it is still freed on every path.
- The `/` is put back before both `log()` and `db_delete()`.
- `db_delete()` only uses `name` as a lookup key and does not keep it.
- Deleting the current entry while `hashtable_iterate()` is running is safe, because the iterator saves `e->next` before calling the callback. Deleting normal orphaned nodes already relied on this.

The bug was introduced by `549c4238b939` (Xen 4.18), which replaced `do_tdb_delete(NULL, &key, NULL)` (the full key) with `db_delete(NULL, name, NULL)` (the shortened name).

**Two side effects, found by reading the code only:**
- With `conn == NULL`, `db_delete()` gives the node's memory allowance back to the **node owner** (`get_acc_domid()`). But a transaction node was charged to the **transaction owner** when it was written. The transaction owner can no longer be worked out from an orphaned key.
- If the node owner's domain no longer exists, `domain_acc_add()` calls `corrupt()`, which calls `check_store()` again while the outer `hashtable_iterate()` is still running. If the nested pass deletes the entry the outer loop saved as "next", the outer loop then reads freed memory. This hazard already existed for normal orphaned nodes, and 0017 makes orphaned transaction nodes reach it too. I recommend a re-entry guard in `check_store()`. **This has not been demonstrated.** Orphaned transaction nodes only appear when the store is already damaged.

**Part 2, `ignore_connection()`.**
- Each delayed request is a talloc child of its request buffer. Freeing the buffer frees the request, and the request's destructor `undelay_request()` unlinks it. Using `list_for_each_entry_safe` is therefore correct.
- Nothing can re-enter from `call_delayed()`: only `XS_TRANSACTION_START` and `do_lu_start()` are ever delayed, and neither one ignores its own connection.
- For socket connections there is no double free, because `talloc_free(conn)` runs after the list is already empty.
- The commit message's live-update example is wrong. `read_state_connection()` calls `ignore_connection()` **before** `read_state_buffered_data()` puts the restored delayed requests back, so that path is not covered.

**New edge case (shown with sanitizer test t18).**
- `lu_status` is a talloc child of the connection that started the live update.
- For a ring (domain) connection, 0017 now drops the queued `do_lu_start()` request, but `lu_status` survives, because the connection is kept alive.
- From then on, `lu_is_pending()` stays true. Every `XS_TRANSACTION_START` from a connection without an open transaction is delayed forever, or that connection stalls, until the connection is finally freed.
- Socket connections do not have this problem, because their `lu_status` is freed together with the connection.

**Practical effect on Qubes: low.** Qubes dom0 talks to xenstored over the socket, and Qubes does not use xenstored live update. It is still a correctness bug worth fixing upstream. `patches-fixed/0018` aborts the session the same way `xenstore-control live-update -a` does.

## 4. Where C6 belongs in the Qubes threat model

**What is established:**
- Any HVM guest kernel that has the emulated IO-APIC can crash a release-build hypervisor. That means `XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI` in `libxl_x86.c`, which covers `sys-net`, `sys-usb`, Windows and other HVM qubes.
- PVH qubes are not affected: they only get `XEN_X86_EMU_LAPIC`.
- The bad access is a NULL+0x18 read or write. The lower half of the address space is unmapped while Xen runs an HVM vCPU (the pre-fix log shows an empty `L4[0]`). So the result is always a fatal page fault, with no controlled write and no information leak.
- The demonstration ran on nested Xen 4.19.6 with Qubes Kconfig and a custom dom0. It did not run in a real Qubes dom0.

**What the Qubes policy says.** The Qubes XSA tracker states: *"we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS. Therefore, if an XSA pertains only to DoS attacks against Qubes, the value in the 'Is Qubes Affected?' column will be No."* XSA-463, a guest-triggered hang in the HVM stdvga code, was marked "No" for this reason.

**Recommendation:**
1. File C6 under `advisories/02-outside-threat-model-worth-fixing/`. It is a crash-only host bug, not a QSB, and it does not pass the workspace's strict QSB bar. The report's label "IN THREAT MODEL — HIGH (QSB / XSA Candidate)" should become something like "Outside Qubes threat model (DoS only); upstream XSA candidate".
2. Do not contact the Qubes security team about C6. Qubes' own bar is not met for crash-only bugs, and Qubes picks up XSAs through its tracker.
3. **Report C6 privately to `security@xenproject.org` before anything about it is published.**
   - Under Xen's security policy, a guest that can crash the host is XSA material.
   - It affects every x86 deployment of Xen 4.9 and later that runs HVM guests, not only Qubes.
   - It is still unfixed in `staging` as of 2026-12-04.
   - Until that disclosure process is finished, keep the PoC details and the exact trigger out of the public repository.
4. For the other findings:
   - C4 is an unproven race, and at most a crash.
   - C3 is only reachable from a stub domain, is crash-only, and upstream did not treat it as an XSA.
   - C1 is reachable from dom0 only.
   - C2 is a functional bug.
   - C5 is xenstored hygiene.

   All five belong in `02`, marked "no security impact demonstrated" where that applies.

## 5. Corrected patches (`patches-fixed/`)

All seven apply with `git am --whitespace=error` on the rebuilt base. The resulting tree equals branch `verify-opus-p1b/fixed`, and the tree after 0017 equals the reviewed series. Checksums are in `patches-fixed/SHA256SUMS.txt`.

| File | Change | Code |
|---|---|---|
| `0012-…` | `Fixes: 9f44b08f7d0e`, `Fixes: 1e0d090f9df4`, explains why the device model is never notified | identical |
| `0013-…` | Notes on multi-MSI and lifetime, plus the remaining `pdev` TODO | identical |
| `0014-…` | Upstream author, date, message and `Signed-off-by` restored, `master commit/date` added, backport note | identical |
| `0015-…` | Commit message corrected (`ulen == 0`, no out-of-bounds read) | identical |
| `0016-…` | `Fixes: 343eb57023c7` and the bounds argument | identical |
| `0017-…` | `Fixes: 549c4238b939`, note on memory accounting, live-update restore path not covered | identical |
| `0018-…` (new) | `lu_abort_for_conn()` in `lu.c`/`lu.h`, called from `ignore_connection()`; no-op stub when built with `NO_LIVE_UPDATE` | +19 lines |

## 6. What was verified

| Check | Result | Log |
|---|---|---|
| Base rebuilt; blob hashes before/after each patch match the `index` lines | 10 of 10 files match | `logs/mk-base.log` |
| Hypervisor `-Werror` build, Qubes Kconfig, release (`p1b-base`, `p1b-0017`) | `MAKE_RC=0` for both | `logs/build-xen-p1b-*.log` |
| `objdump` before/after for `hvm_mmio_accept.cold` and `vioapic_write` | returns 1 → returns 0; store to NULL+0x18 → early return | section 3.1 |
| xenstored `-Werror` build (`p1b-0017`, fixed series, fixed series with `-DNO_LIVE_UPDATE`) | rc 0 for all three | `logs/tools-build-p1b-0017.log`, `logs/xenstored-build-verify-fixed*.log` |
| t18: real xenstored objects with ASan/UBSan, ring connection owns a live update, then `ignore_connection()` | `p1b-0017`: FAIL (still pending); fixed series: PASS; socket reference case: PASS in every version; 0 sanitizer reports | `logs/t18-lu-ignore-*.log` |

In t18, the `p1b-0016` run (before 0017) shows "still pending" only because the test uses a stub delayed function. In the real daemon, the queued `do_lu_start()` would later finish or time out the session itself.

**Not done:**
- No live dom0 test and no re-run of the nested test.
- No adversarial review by Fable or Gemini.
- No live trigger for C4.
- The 0017 accounting and re-entry observations were not demonstrated.

My hypervisor binary hashes differ from the lane's. That is expected: the build path and time differ, and my base has no 0011. These builds only check that the code compiles; they are not a reproducible-build claim.

## 7. Other observations (no security impact demonstrated)

- `relocate_portio_handler()` (`intercept.c`, also in `staging`) uses `(handler->portio.size = size)`, an assignment where a comparison was meant. The current callers pass matching sizes, so it is harmless today.
- `domain_conn_reset()` (the `XS_INTRODUCE` reset path) also leaves delayed requests queued. This is the same gap that 0017 closes for `ignore_connection()`.
- The test host was the SSH alias `aws` (`<redacted-host>`). It is not the `<redacted-lab-ip>` host listed in `AGENTS.md`.

## 8. Files in this directory

- `review.md`: this report.
- `patches-fixed/0012..0018*.patch` and `SHA256SUMS.txt`.
- `patches-in/`: read-only copies of the lane's patches, with their checksums verified.
- `tests/t18-lu-ignore/`: `test-lu-ignore.c`, `run.sh` and build logs.
- `logs/`: base rebuild log, build logs and t18 logs.
- `work/`: scripts, commit messages, build trees.
- `src/`: xen.git, the Qubes vmm-xen checkout, the public lab repo snapshot and the `xen-base` worktree. Branches: `p1b-base`, `p1b-0017`, `verify-opus-p1b/fixed`.
