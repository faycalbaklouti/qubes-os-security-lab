# Xen reports: patchless plan (revised 22 Dec 2026)

This internal plan covers 19 new xen-devel reports, three follow-ups and eight security records. S1 was sent. S2 is queued. Nothing here authorizes a submission.

Stefano Stabellini asked for bug reports without patches on 15 Dec (msg01088). Our reply msg01164 ruled out sending 2/2 or resending earlier RFC patches. Describe the affected user, the trigger, the affected branches and where the problem occurs. Explain the fix in words and link the evidence. For xen-devel, explain why Xen 5.1 permits a public report, as 5.5 requires. No diffs, test commits or sign-off and test trailers.

Checked against xen.git `staging` and `master` 28bd01fa26a3, stable-4.17 8c9ebf3f31a4, 4.18 8ebd3d91128b, 4.19 f671f965a517, 4.20 fd2ecf4e2b7b, 4.21 5304bfb1577b and 4.22 59e7e3917930. Recipients come from `scripts/get_maintainer.pl --no-git -f` on staging. Message-IDs come from the lore.kernel.org thread feeds and the xen-devel archive. The xen-devel links use tracker commit 7aa9765817721365bdbc62be77855b9d8e049244. S1 and S2 use their own proof revisions.

## Rules for the writer lanes

- Use a plain component and symptom for a new subject. A reply keeps the thread subject with `Re:`.
- Cite the commit and subject in prose, not a patch trailer. Recheck the history before writing.
- Do not discuss S1 through S8 on xen-devel. Keep S5 (`__do_iommu_page_fault()`) out of N5, N12 and row 6 if reopened.
- Proof pages that say "needed" get a proof lane first. A report that can't get a run says plainly that it is source-verified.
- The shared 12 Dec proof directory has a date in its name. Use the publisher’s `PROOF_URL` when preparing external text.
- Disclosure: the mail ends with the one-sentence `Written with AI assistance: ...` line, naming the models from the lane records.
- A designated writer prepares each report separately. The plan, council review, style check and mail judge are required before submission.

## xen-devel: new patchless reports (19)

### N1 x86/HVM: saving an HVM guest stores variable MTRR 0 in every slot

| | |
|---|---|
| Rows | 1 (p1-0016) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/hvm/mtrr.c`: `hvm_save_mtrr_msr()` copies `var_ranges[0]` in its loop |
| Introduced by | 343eb57023c7 ("x86/hvm: introduce hvm_save_mtrr_msr_one()") |
| Affected | 4.12.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xen__staging-rfc-e2e-2026-12-12 (`xen-hvm-mtrr-save-1`: ranges 1-7 lost before) |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: the control domain saves the guest, and only that guest's memory types are wrong after restore (steps 1 and 3).

Fix in words: store `var_ranges[i]` for slot `i`.

### N2 x86/vpt: pt_irq_vector() reads the vPIC state for an IO-APIC routed timer

| | |
|---|---|
| Rows | 2 (p1-0004) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/hvm/vpt.c`: `pt_irq_vector()` indexes `vpic[isa_irq >> 3]` without checking `pt->source` |
| Introduced by | 14c3f68a5736 ("x86/vpt: add support for IO-APIC routed interrupts") |
| Affected | 4.11.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: UBSAN build of staging, XTF HVM guest with an HPET timer on GSI 20 while the PIT runs |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: the read stays inside the guest's own `struct hvm_domain` and changes only its timer accounting (step 3).

Fix in words: take the vPIC path only for `PTSRC_isa` timers.

### N3 x86emul: register forms of PEXTRB/PEXTRW keep stale upper bits, and VPCMPESTRI/M honour VEX.W outside 64-bit mode

| | |
|---|---|
| Rows | 4 (X44-0078-03), 5 (s1-0007) |
| Thread | new thread (two small emulator bugs, one mail; the writer may split them) |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/x86_emulate/x86_emulate.c`: the `pextr` path writes 1 or 2 bytes then sets `dst.bytes = 4`; case `0f3a 0x60..0x63` keeps `vex.w` when `!mode_64bit()` |
| Introduced by | 2ea85993ebe5 ("x86emul: support SSE4.1 insns"); 175fcf2b489c ("x86emul: support SSE4.2 insns") |
| Affected | 4.9.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: `tools/tests/x86_emulator` runs on staging with the two input cases, listed on the proof page (no test commit) |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: both give a wrong result in the guest's own registers only (step 3).

Fix in words: zero the destination for register forms. Ignore VEX.W outside 64-bit mode, as the `pextr` path already does.

### N4 AMD/IOMMU: MSI and HPET IRTEs are allocated under the raw BDF, not the requestor ID

| | |
|---|---|
| Rows | 8 (s1-0001) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Jason Andryuk <email>, Teddy Astie <email> |
| Code | `xen/drivers/passthrough/amd/iommu_intr.c`: `update_intremap_entry_from_msi_msg()` line 457 and `amd_setup_hpet_msi()` lines 703-706 pass the BDF to `get_intremap_lock()`/`alloc_intremap_entry()` while lookups and frees use `get_dma_requestor_id()` |
| Introduced by | 2ca9fbd739b8 ("AMD IOMMU: allocate IRTE entries instead of using a static mapping"); dcbff3aeac60 ("AMD IOMMU: also allocate IRTEs for HPET MSI") |
| Affected | 4.4.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: nested Xen with QEMU `amd-iommu,intremap=on` and a conventional PCI device behind a `pcie-pci-bridge`; otherwise the report says it is source-verified |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: dom0 enabling MSI on an aliased device, or boot-time HPET setup (step 1). Guests with shared-alias devices are outside SUPPORT.md.

Fix in words: use the requestor ID for allocation in both functions.

### N5 IOMMU/x86: quarantine set-up clears MFN 0 on the second de-assign of an RMRR or IVMD device

| | |
|---|---|
| Rows | 9 (item 5-06) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Jason Andryuk <email>, Teddy Astie <email> |
| Code | `xen/drivers/passthrough/vtd/iommu.c` `intel_iommu_quarantine_init()` and `xen/drivers/passthrough/amd/iommu_map.c` `amd_iommu_quarantine_init()` clear `pdev->arch.leaf_mfn`, still 0 for such devices |
| Introduced by | 14dd241aad8a ("IOMMU/x86: use per-device page tables for quarantining") |
| Affected | 4.17.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__quarantine-mfn0-wipe |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: only the control domain assigns and de-assigns devices (step 1).

Fix in words: skip the clear when no leaf page was allocated, or allocate one before clearing.

### N6 x86/AMD: CPU bring-up writes the core-shared legacy SSBD bit without the per-core lock (AMD and Hygon)

| | |
|---|---|
| Rows | 10, 11 (X44-0322-01, V-009-02) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/cpu/amd.c`: `amd_init_ssbd()`/`set_legacy_ssbd()` at line 657, before topology is known; `xen/arch/x86/cpu/hygon.c:40` reaches the same path |
| Introduced by | f6cd15188e09 ("amd/msr: implement VIRT_SPEC_CTRL for HVM guests using legacy SSBD") |
| Affected | 4.17.0 and later: stable-4.17 to stable-4.22, staging (Zen 1, Zen+, Hygon) |
| Proof | needed: write up the B3 emulated runs; the page says "emulated CPU model, not real silicon" |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: CPU online and SMT changes come from the control domain (step 1).

Fix in words: take the `ssbd_ls_cfg` lock and respect the core count at bring-up.

### N7 xen/sched: credit2 moves a polling vCPU without its urgent count

| | |
|---|---|
| Rows | 12, 13 (X44-0021-02, V-003-01) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Dario Faggioli <email>, Juergen Gross <email>, George Dunlap <email>, "Daniel P. Smith" <email> |
| Code | `xen/common/sched/core.c` `vcpu_urgent_count_update()` and `sched_set_res()`; credit2 placement and balance paths in `xen/common/sched/credit2.c` |
| Introduced by | ff38d3faa7d0 ("credit2: add a callback to migrate to a new cpu"); b6fa4c81b24e ("xen: sched: implement vcpu hard affinity in Credit2") |
| Affected | 4.2.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: kit run with `credit2_runqueue=cpu`, a polling PV XTF guest, per-CPU `sched_urgent_count` read in a test build |
| State | proof work first; the writer reads the unmerged refactor 2026-09/msg01570 (Ruslan Ruslichenko) and says how this relates |

Why it isn't a security issue under Xen 5.1: two host CPUs stay limited to shallow C-states. No crash or disclosure (step 3).

Fix in words: move the urgent count whenever the scheduler changes `v->processor`.

### N8 hypfs: concurrent reads share one static path buffer

| | |
|---|---|
| Rows | 14 (p1-0015) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Juergen Gross <email>, "Daniel P. Smith" <email> |
| Code | `xen/common/hypfs.c`: `do_hypfs_op()` uses `static char path[]` under a shared read lock |
| Introduced by | 5b5ccafb0c42 ("xen: add basic hypervisor filesystem support") |
| Affected | 4.14.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xen__staging-rfc-e2e-2026-12-12 (`xen-hypfs-path-buffer-1`) |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: hypfs needs `XSM_PRIV`, so only dom0 reaches it (step 1).

Fix in words: use a per-call buffer, as `hypfs_write_leaf()` does.

### N9 tools/vchan: vchan-socket-proxy adds a failed read to its input size

| | |
|---|---|
| Rows | 17 (advisory 31 bug 3) |
| Thread | new thread (split from the libxenvchan thread) |
| To | xen-devel@lists.xenproject.org |
| Cc | Anthony PERARD <email> |
| Additional Cc | Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com> as author of `14fe3ace50c3`, not returned by `get_maintainer.pl --no-git` |
| Code | `tools/vchan/vchan-socket-proxy.c` data loop: on `EAGAIN`, `read()` returns -1, the verbose `fprintf("%.*s", ret, ...)` at line 343 gets -1 and `insiz += ret` at line 359 underflows |
| Introduced by | 14fe3ace50c3 ("tools: add simple vchan-socket-proxy") |
| Affected | 4.14.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready for the crash: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xen__staging-rfc-e2e-2026-12-12 (`xen-vchan-socket-proxy-eagain-1`); the verbose print is source-verified |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: the socket peer is libxl in dom0 (step 1).

Fix in words: on `ret < 0` with `EAGAIN`, skip the print and the size update.

### N10 xenconsoled: one timestamp flag is shared by every guest log

| | |
|---|---|
| Rows | 18 (X44-0212-05) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Anthony PERARD <email> |
| Code | `tools/console/daemon/io.c`: static `log_time_guest_needts` (line 73) |
| Introduced by | 7b1566db123d ("xenconsoled: don't force newline with timestamps") |
| Affected | 3.3.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: `xenconsoled --timestamp=guest` with two PV guests printing partial lines |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: only log formatting changes. No bytes move between logs (step 3).

Fix in words: keep the flag in `struct console`, next to `log_fd`, so each console of each domain has its own.

### N11 ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped

| | |
|---|---|
| Rows | O2 (recheck item 2) |
| Thread | new thread (never on xen-devel; reported to security@ on 16 Dec, acknowledged, public from the start) |
| To | xen-devel@lists.xenproject.org |
| Cc | Andrew Cooper <email>, Anthony PERARD <email>, Michal Orzel <email>, Jan Beulich <email>, Julien Grall <email>, "Roger Pau Monné" <email>, Stefano Stabellini <email>, Teddy Astie <email> |
| Code | `xen/common/ioreq.c`: `ioreq_server_alloc_pages()` frees the ioreq page when the bufioreq allocation fails, while the legacy GFN mapping stays; `xen/arch/x86/hvm/ioreq.c:138` defines `hvm_map_ioreq_gfn()` |
| Introduced by | 6e387461ed6d ("x86/hvm/ioreq: add a new mappable resource type...") |
| Affected | 4.11.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__ioreq-alloc-pages-free-gfn |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges over its target (step 1). The mail says it went to the security team first.

Fix in words: undo only what the failing call set up, and never free a page that is still mapped.

### N12 VT-d: alloc_remap_entry() returns the end of the free block for multi-vector MSI

| | |
|---|---|
| Rows | 45 (item 5-01) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/drivers/passthrough/vtd/intremap.c`: `alloc_remap_entry()` returns `i`, the last entry found, not the first of the `nr` block |
| Introduced by | 3eb214917f45 ("VT-d: enable for multi-vector MSI") |
| Affected | 4.4.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__vtd-multi-msi-irte-overwrite |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges (step 1).

Fix in words: return `i + 1 - nr`.

### N13 x86/irq: a multi-vector MSI request with an explicit pirq skips the vector count check

| | |
|---|---|
| Rows | 46 (item 5-03) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email>, "Daniel P. Smith" <email> |
| Code | `xen/arch/x86/irq.c`: `allocate_pirq()` checks `*nr` only when `pirq < 0` |
| Introduced by | d1b6d0a02489 ("x86: enable multi-vector MSI") |
| Affected | 4.4.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__multi-msi-explicit-pirq-crash |
| State | Qubes #11439 closed as `not_planned`. `XEN-U39-03-mail` was superseded; only the hold record remains. Use N13 alone, subject to the public reporting policy. |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges (step 1).

Fix in words: check the count for explicit pirqs too.

### N14 x86/pt: the passthrough MSI bind misses two type checks

| | |
|---|---|
| Rows | 47 (item 5-04), 48 (item 5-05) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/drivers/passthrough/x86/hvm.c`: `pt_irq_create_bind()` (line 414) and `pt_irq_destroy_bind()` (line 620) call MSI helpers on a GSI pirq; `xen/arch/x86/hvm/vmsi.c:594` reads `pdev->msix` for a device without MSI-X |
| Introduced by | 69d99d1b223f ("x86/pt: add a MSI unmask flag to XEN_DOMCTL_bind_pt_irq"); 8c97eb6551f2 ("x86/pt: mask MSI vectors on unbind"); 23b9e9a992b3 ("x86/vMSI-X: drop pci_msix_get_table_len()") |
| Affected | 4.8.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__pt-irq-msi-type-checks |
| State | Qubes #11436 closed as `not_planned`. `XEN-U39-05-mail` was superseded; only the hold record remains. Use N14 alone, subject to the public reporting policy. |

Why it isn't a security issue under Xen 5.1: the caller is a device model or dom0 (step 1).

Fix in words: refuse an MSI bind for a non-MSI pirq, and an MSI-X table for a device without MSI-X.

### N15 x86/MSI-X: an early setup error leaves host_maskall set

| | |
|---|---|
| Rows | 49 (item 5-07) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email>, "Daniel P. Smith" <email> |
| Code | `xen/arch/x86/msi.c`: `msix_capability_init()` error exits |
| Introduced by | 0dba393db073 ("x86/MSI-X: access MSI-X table only after having enabled MSI-X"); for the -ENODATA exit, beb54596cfda ("x86/MSI-X: restrict reading of table/PBA bases from BARs") |
| Affected | 4.6.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__msix-host-maskall-leak |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: the caller is a device model or dom0 (step 1).

Fix in words: restore `host_maskall` on every error exit.

### N16 x86/MSI-X: the PBA end is computed in longs, not bytes

| | |
|---|---|
| Rows | 50 (item 5-11) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email>, "Daniel P. Smith" <email> |
| Code | `xen/arch/x86/msi.c:846-847`: `PFN_DOWN(pba_paddr + BITS_TO_LONGS(nr_entries) - 1)` |
| Introduced by | b5aadd4248d6 ("x86: protect MSI-X table and pending bit array from guest writes") |
| Affected | 4.1.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: a QEMU MSI-X device whose PBA crosses a page; show the trailing page missing from `mmio_ro_ranges`, or say source-verified |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: it needs a device model or dom0 (step 1).

Fix in words: multiply by `sizeof(unsigned long)`.

### N17 x86/HVM: a failed pinned cache-attribute request still flushes all caches

| | |
|---|---|
| Rows | 52 (p1-0014 residual) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/hvm/mtrr.c`: `hvm_set_mem_pinned_cacheattr()` reaches the flush with `rc < 0` |
| Introduced by | ab2d47eb1353 ("x86/HVM: serialize pinned cache attribute list manipulation"); stable-4.17 has it as a2a915b3960e |
| Affected | 4.18.0 and later, plus stable-4.17 through the backport: stable-4.17 to stable-4.22, staging |
| Proof | needed: test-build counter of flushes during failing pin requests |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges (step 1).

Fix in words: return before the flush when the request failed.

### N18 x86/hvm: XEN_DMOP_inject_event accepts any type, vector and error code

| | |
|---|---|
| Rows | 53 |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email>, "Daniel P. Smith" <email>, Jason Andryuk <email> |
| Code | `xen/arch/x86/hvm/dm.c` (`XEN_DMOP_inject_event`), with `xen/arch/x86/hvm/svm/svm.c` and `xen/arch/x86/hvm/vmx/vmx.c` |
| Introduced by | 58cbc034dc62 ("dm_op: convert HVMOP_inject_trap and HVMOP_inject_msi") |
| Affected | 4.9.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges. A release build crashes only the target (steps 1 and 3).

Fix in words: validate the type, the vector and the error code before injecting.

### N19 libxl: the QMP client asserts when the device model answers early

| | |
|---|---|
| Rows | 55 (advisory 31 bug 7) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Anthony PERARD <email>, Juergen Gross <email> |
| Code | `tools/libs/light/libxl_qmp.c:1514`: `assert(!ev->tx_buf)` |
| Introduced by | a40e753fa1fe ("libxl_qmp: Implementation of libxl__ev_qmp_*") |
| Affected | 4.12.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xen__staging-rfc-e2e-2026-12-12 (`xen-libxl-qmp-early-reply-1`) |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: the QMP peer is the device model (step 1).

Fix in words: treat an early reply as a protocol error instead of asserting.

## xen-devel: follow-ups in our own threads (3)

These continue a thread we started, with `In-Reply-To:` and `References:` set to our first mail. They don't resend the patch. They say what the earlier mail lacked: the reproducer or proof link, and the fix in words.

### T1 tools/xenstored: DOMID_ANY from a socket client crashes xenstored

| | |
|---|---|
| Rows | 15 (item 26) |
| Thread | reply in thread: In-Reply-To `<email>` (msg00883, 11 Dec, no replies) |
| To | xen-devel@lists.xenproject.org |
| Cc | Juergen Gross <email>, Julien Grall <email>, Anthony PERARD <email> |
| Code | `tools/xenstored/domain.c:1784`: `domain_alloc_permrefs()` reads `conn->domain->features`, NULL for socket connections |
| Introduced by | 42aeed3b533b ("tools/xenstored: add support for "all domains" node permission") |
| Affected | 4.22.0 and staging only |
| Proof | needed: one 4.22 kit run (dom0 socket client, `XS_SET_PERMS` with a DOMID_ANY entry, xenstored exits) and a proof page |
| State | proof work first |

Why it isn't a security issue under Xen 5.1: only a dom0 process on the socket reaches it (step 1).

Fix in words: use `feature_available()`, which already handles socket connections.

### T2 ioreq: the legacy ioreq page goes back into the guest P2M after it was freed

| | |
|---|---|
| Rows | O1 (recheck item 1) |
| Thread | reply in thread: In-Reply-To `<email>` (msg00877, 11 Dec, no replies) |
| To | xen-devel@lists.xenproject.org |
| Cc | Andrew Cooper <email>, Anthony PERARD <email>, Michal Orzel <email>, Jan Beulich <email>, Julien Grall <email>, "Roger Pau Monné" <email>, Stefano Stabellini <email>, Teddy Astie <email> |
| Code | `xen/arch/x86/hvm/ioreq.c` `hvm_add_ioreq_gfn()` and the enable, disable and unmap paths in `xen/common/ioreq.c` |
| Introduced by | 85a787c97be0 ("ioreq-server: remove p2m entries when server is enabled"), as msg00877 says; the writer checks 3fefa0f15d0f |
| Affected | 4.5.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7aa9765817721365bdbc62be77855b9d8e049244/advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges (step 1). The reply says it was also sent to the security team (10 Dec, follow-up 21 Dec 08:52 UTC), which had it as public from the start.

Fix in words: do not put the page back into the guest map once it was freed, and drop the mapping before freeing.

### T3 x86/passthrough: Xen takes the PCI device and INTx numbers of a bind unchecked

| | |
|---|---|
| Rows | O4 (recheck item 4) |
| Thread | reply in thread: In-Reply-To `<email>` (msg00879, 11 Dec, no replies) |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Teddy Astie <email>, "Daniel P. Smith" <email> |
| Code | `xen/drivers/passthrough/x86/hvm.c:422-462` `pt_irq_create_bind()`; `xen/arch/x86/hvm/irq.c` `__hvm_pci_intx_deassert()` has only an `ASSERT()`; `xen/arch/x86/domctl.c:628-636` and line 656 are the bind and unbind sites from msg00879 |
| Introduced by | fbe487b996b5 ("PCI passthru: VT-d I/O hooks."), as msg00879 says; later code from 85715f4bc7c9 and fba004942682 |
| Affected | 3.2.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__pt-irq-device-intx-bounds |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges (step 1).

Fix in words: refuse a device above 31 or an INTx above 3 in the domctl.

## xen-devel: already reported, no new mail (5 rows)

| Rows | Thread (Message-ID) | Why no mail |
|---|---|---|
| 3 (item 21, vHPET) | msg00936 `<email>` | already has the description, reproducer and proof link; debug-build crash only |
| 6 (item 22 part 1, `clear_fault_bits()`) | msg00926 `<email>`, last ours msg01164 `<email>` | described with a QEMU reproducer; nobody asked for more after msg01030 and msg01164. Not Wave 1, no `"priority": "maintainer"` |
| 7 (item 22 part 2, RMRR scope) | msg00926 | the cover letter describes it; msg01030 and msg01164 promised that 2/2 stays unsent. Introduced by f800030ddb9d ("Restructure VT-d device scope and PCI bridge handling") |
| 16 (item 30, libxenvchan) | msg00784 `<email>` | already has the reproducer and a proof link |
| 44 (item 7, PoD) | msg00937 `<email>` | already has the timing and proof. A reply, if a maintainer asks, describes the `memory.c` and `p2m-pod.c` fixes separately and adds Daniel P. Smith to Cc |

If a maintainer asks a question in one of these threads, the answer goes there, as a `"priority": "maintainer"` item.

## security@xenproject.org (8 reports)

These records include sent and queued mail, not eight new assignments. The only recipient is `security@xenproject.org`. A new report states who the attacker is, what they control, which boundary they cross, the precondition and what was shown. Cite any existing public record and request no embargo. Commit references identify the relevant change, not necessarily the first vulnerable release. For S1, c7b091601998 moved an existing definition into shared code.

### S1 32-bit PAE guest walk reads past the PDPT page

| | |
|---|---|
| Rows | 57, 58 |
| To | security@xenproject.org |
| Cc | none |
| Code | xen/arch/x86/mm/guest_walk.c; xen/arch/x86/include/asm/guest_pt.h:174; xen/common/compat/memory.c |
| Introduced by | c7b091601998 ("x86: Move guest_l*e definitions into common code") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f5cc901d32d1b98cc30e17d6087f123ae124227a/proofs/xenproject__xen__pae-pdpt-page-overrun/README.md |
| State | Sent `XEN-X0020-mail` on 2026-12-21T17:16:11Z, Message-ID `<email>`. Do not resend. Qubes tracking (`sec:mid`) assigned to `XEN-QI-W-X0020`; that writer is paused, not filed. |

### S2 PV x87 store reaches the NULL `put_fpu` hook

| | |
|---|---|
| Rows | 59 |
| To | security@xenproject.org |
| Cc | none |
| Code | xen/arch/x86/x86_emulate/, xen/arch/x86/pv/ro-page-fault.c |
| Introduced by | abf5fb62f73d ("x86/HVM: eliminate custom #MF/#XM handling") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0bb63c2fc19ff3d7c2d7244fe0fa2c0dc73562ee/proofs/xenproject__xen__ptwr-x87-null-put-fpu/README.md |
| State | Proof published. The writer queued `XEN-X0075-mail`; no send receipt. Do not duplicate. No Qubes ticket for a DoS-only host crash. |

### S3 guest console output: `vlapic_ipi()` WARN and compat `XENMEM_exchange` printk

| | |
|---|---|
| Rows | 60, 61 |
| To | security@xenproject.org |
| Cc | none |
| Code | xen/arch/x86/hvm/vlapic.c:513 (staging), vlapic_ipi(); xen/common/compat/memory.c:202 (staging), compat_memory_op() |
| Introduced by | 7242e0dc2c6c ("hvm: Improve APIC INIT/SIPI emulation, fixing it for call paths other than x86_emulate()."); b8a7efe8528a ("Enable compatibility mode operation for HYPERVISOR_memory_op, HYPERVISOR_update_descriptor, HYPERVISOR_update_va_mapping. This also introduces infrastructure to do argument translation.") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | Guest test pending; compat path tested from dom0 only. |
| State | Gated. The compat printk was observed from dom0 only. Require guest evidence or label the report source-only. No host stall or fixed output rate was demonstrated. |

### S4 `vmx_vmenter_helper()` skips INVEPT with `vpid=0`

| | |
|---|---|
| Rows | 62 |
| To | security@xenproject.org |
| Cc | none |
| Code | xen/arch/x86/hvm/vmx/vmx.c: vmx_vmenter_helper(); p2m-ept.c relies on it |
| Introduced by | 8eb223559992 ("x86/ept: invalidate guest physical mappings on VMENTER") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | Source and build only. |
| State | Gated. Require a staging boot with `vpid=0` or explicitly limit the report to the source review. |

### S5 `__do_iommu_page_fault()` reads one fault register past the array

| | |
|---|---|
| Rows | 63 |
| To | security@xenproject.org |
| Cc | none |
| Code | xen/drivers/passthrough/vtd/iommu.c: __do_iommu_page_fault() (>= instead of >) |
| Introduced by | ccfe4e08455f ("Intel vt-d specific changes in arch/x86/hvm/vmx/vtd.") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | Source only; layout unconfirmed. |
| State | Source only. The result depends on the register array ending at the mapped page boundary. No such host layout was demonstrated. |

### S6 xenstored: stale permissions match a domain that reuses a dead domain's ID

| | |
|---|---|
| Rows | 64 |
| To | security@xenproject.org |
| Cc | none |
| Code | tools/xenstore/xenstored_transaction.c:415-417 (4.17); tools/xenstored/transaction.c:404-408 (4.18-4.21), :406-410 (4.22 and staging) |
| Introduced by | 496306324d8d ("tools/xenstore: revoke access rights for removed domains"); 4.22 and staging only: cdbcfd5d0552 ("tools/xenstored: remove permissions related to dead domain") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | Harness only; see msg00882. |
| State | Harness only. Public RFC msg00882 `<email>`. All seven heads contain `domain_tree_remove_sub()`. The 4.22 change adds non-owner cleanup. On all seven, `write_node_raw()` calls `domain_adjust_node_perms()`, but `finalize_transaction()` writes directly via `do_tdb_write()` on 4.17 or `db_write()` thereafter. This is source coverage, not seven live tests. |

### S7 xenstored: transaction records of missing nodes aren't charged to the quota

| | |
|---|---|
| Rows | 65 |
| To | security@xenproject.org |
| Cc | none |
| Code | tools/xenstore/xenstored_transaction.c:267-313 (4.17); tools/xenstored/transaction.c (4.18 onward), access_node() |
| Introduced by | 0d4a8ec7a93f ("tools/xenstore: add infrastructure to keep track of per domain memory usage"); f2bebf72c4d5 ("xenstore: rework of transaction handling") |
| Affected | stable-4.17 to stable-4.22, staging |
| Proof | Harness only; see msg00880. |
| State | Harness only. Item 24, public RFC msg00880 `<email>`. Item 23 (row 76) is separate: msg00881 `<email>`, security@ Cc reply `<email>`. Do not resend it. |

### S8 libxenguest LZ4: dom0 guest kernel decoding and output length

| | |
|---|---|
| Rows | 68, 31 |
| To | security@xenproject.org |
| Cc | none |
| Code | tools/libs/guest/xg_dom_decompress_lz4.c (stable-4.17 to stable-4.21); xen/common/lz4/decompress.c: lz4_uncompress_unknownoutputsize() (compiled into dom0 libxenguest by tools/libs/guest/xg_dom_decompress_lz4.c #ifndef __MINIOS__ on 4.17-4.21); lz4_uncompress() is __init (boot only) |
| Introduced by | 84f04d8f0dbf ("libxc: add LZ4 decompression support"); e850049bbc83 ("xen: add LZ4 decompression support") |
| Affected | stable-4.17 to stable-4.21 only |
| Proof | Userspace check pending. |
| State | Gated on the stable-4.21 userspace ASan check. `Makefile.common:46` includes the decoder in x86 dom0 on 4.17 to 4.21. The boot-only path stays in the tracker. Stable-4.22 and staging use system liblz4 (38492dc098a1). |

Rows 66, 67, 69 and 70 stay in the tracker. Row 66 remains on hold: the model shows no harm path. Row 67 does not use `xdest_base` after loading. Row 69 has no caller. Row 70 checks each access.

## Queue items that conflict with this plan

The following records are holds, not permission to send. Keep the five remaining JSON manifests out of dispatch. Check the existing thread and the current queue before any later action.

| Report | Manifest | State on 22 Dec |
|---|---|---|
| N13 | `XEN-U39-03-mail.json` | Superseded. Hold record only, absent from `items/`. |
| N14 | `XEN-U39-05-mail.json` | Superseded. Hold record only, absent from `items/`. |
| T2 | `XEN-11325-RFC.json` | Held in `held/`, still in `items/`. The security follow-up was sent on 21 Dec at 08:52 UTC. T2 concerns msg00877 only. |
| N1 | `XKe2e2-xen-xen-hvm-mtrr-save.json` | Held RFC. Manifest still in `items/`; do not send the patch. |
| N8 | `XKe2e2-xen-xen-hypfs-path-buffer.json` | Held RFC. Manifest still in `items/`; do not send the patch. |
| N9 | `XKe2e2-xen-xen-vchan-socket-proxy-eagain.json` | Held RFC. Manifest still in `items/`; do not send the patch. |
| N19 | `XKe2e2-xen-xen-libxl-qmp-early-reply.json` | Held RFC. Manifest still in `items/`; do not send the patch. |

## Qubes OS issues

The 22 Dec 11:16:54 UTC snapshot lists #11325 (item 1, `sec:high`), #11431 (FRED, `sec:low`), #11435 (item 2, `sec:mid`) and #11437 (item 4, `sec:mid`) as open. #11403 is also open but concerns the Qubes QEMU patch (`bug:low`), not another upstream Xen report.

S1 keeps its `sec:mid` tracking route after the Xen mail. `XEN-QI-W-X0020` was assigned and then paused on 22 Dec. No filed issue or active judge item was found. S2 is a DoS-only host crash and has no Qubes ticket.

#11432, #11433, #11434, #11436, #11438 and #11439 closed as `not_planned` on 21 Dec. No closure remains to schedule.

## Send order and pacing

S1 was sent and S2 is in the queue. Do not duplicate either. The remaining order is S6, S7, S5, S8 after its check, then S4 and S3 after their gates. Evidence requirements still apply.

Non-security submissions stay paused. The sequence below applies only if public reporting resumes. Jan Beulich raised the question of how to handle these contributions on 14 Dec (msg00976).

1. Pilot: N1 first, with T1 if its 4.22 proof is ready. Wait for a reaction. Continue after a working week if nobody objects.
2. Wave 2, live-proven bugs: T2, N11, T3, N12, N5. Then N13 and N14 (the old security@ routes are retired), and N4 after its proof.
3. Wave 3: N2, N3, N8, N9, N10, N15, N17, N18, N19.
4. Wave 4, emulated or source-only: N6, N7, N16.

Within a wave, send at most two or three mails to the same maintainers at once. Stop the next wave whenever a maintainer asks us to slow down or to change the format. Answers to maintainers in any of these threads go first, as `"priority": "maintainer"` items.

Written with AI assistance: GPT-6.3 Astra checked the records and revised the internal plan. No manual testing was performed.
