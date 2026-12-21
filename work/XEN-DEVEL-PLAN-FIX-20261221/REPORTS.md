# Xen reports: patchless plan (revised 21 Dec 2026)

This replaces SERIES.md of XEN-DEVEL-PLAN-20261221. Nothing goes to a Xen Project list as a patch. Every mail is a bug report: what breaks, who can trigger it, why it isn't a security issue under Xen's AGENTS.md 5.1 (one sentence, as its 5.5 asks), a short reproducer, where the bug is, what a fix has to do in words, the affected branches and a link to a public proof page. There is no diff, no `[PATCH]`, no `Signed-off-by:`, no `Tested-by:` and no test commit. Stefano Stabellini asked for exactly this on 15 Dec (2026-12/msg01088), and our reply msg01164 promised it, together with "I won't send 2/2, and I won't resend the RFC patches that are already on xen-devel".

Checked against xen.git `staging` and `master` 28bd01fa26a3, stable-4.17 8c9ebf3f31a4, 4.18 8ebd3d91128b, 4.19 f671f965a517, 4.20 fd2ecf4e2b7b, 4.21 5304bfb1577b and 4.22 59e7e3917930. Recipients come from `scripts/get_maintainer.pl --no-git -f` on staging. Message-IDs come from the lore.kernel.org thread feeds and the xen-devel archive. Proof links point at tracker commit 7aa9765817721365bdbc62be77855b9d8e049244.

## Rules for the writer lanes

- Subject: plain, `<component>: <what breaks>`, no `[PATCH]` or `[RFC PATCH]`. A follow-up keeps the thread's `Re:` subject.
- Write "introduced by commit 0123456789ab ("subject")" in the text; there is no patch, so there is no `Fixes:` tag. The commits below come from `git blame` and `git log -S`; check them on the day of writing.
- A finding that goes to security@ (S1 to S8 below) is never named or hinted at in a xen-devel mail (Xen AGENTS.md rule 1). N4 must not mention `__do_iommu_page_fault()` (S5).
- Proof pages that say "needed" get a proof lane first. A report that can't get a run says plainly that it is source-verified.
- The proof folder name `xen__staging-rfc-e2e-2026-12-12` trips the style check's lab-name detector, because of `e2e-2026-12-12`. Link it as `PROOF_URL` (the publisher puts in the permalink), or link a proof page written for that report, and answer the remaining finding in the lane note.
- Disclosure: the mail ends with the one-sentence `Written with AI assistance: ...` line, naming the models from the lane records.
- Process: plan, council, writer (Claude only), D6 style check, mail judge. Each mail is its own queue item of kind `mail`.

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

Fix in words: zero the destination for register forms; ignore VEX.W outside 64-bit mode, as the `pextr` path already does.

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

Why it isn't a security issue under Xen 5.1: dom0 enabling MSI on an aliased device, or boot-time HPET setup (step 1); guests with shared-alias devices are outside SUPPORT.md.

Fix in words: use the requestor ID for allocation in both functions.

### N5 IOMMU/x86: quarantine set-up clears MFN 0 on the second de-assign of an RMRR or IVMD device

| | |
|---|---|
| Rows | 9 (item 5-06) |
| Thread | new thread |
| To | xen-devel@lists.xenproject.org |
| Cc | Jan Beulich <email>, Andrew Cooper <email>, "Roger Pau Monné" <email>, Jason Andryuk <email>, Teddy Astie <email> |
| Code | `intel_iommu_quarantine_init()` and `amd_iommu_quarantine_init()` clear `pdev->arch.leaf_mfn`, still 0 for such devices |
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
| Code | `xen/arch/x86/cpu/amd.c`: `amd_init_ssbd()`/`set_legacy_ssbd()` at line 657, before topology is known; `hygon.c:40` reaches the same path |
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
| Code | `xen/common/sched/core.c` `vcpu_urgent_count_update()` and `sched_set_res()`; credit2 placement and balance paths in `credit2.c` |
| Introduced by | ff38d3faa7d0 ("credit2: add a callback to migrate to a new cpu"); b6fa4c81b24e ("xen: sched: implement vcpu hard affinity in Credit2") |
| Affected | 4.2.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | needed: kit run with `credit2_runqueue=cpu`, a polling PV XTF guest, per-CPU `sched_urgent_count` read in a test build |
| State | proof work first; the writer reads the unmerged refactor 2026-09/msg01570 (Ruslan Ruslichenko) and says how this relates |

Why it isn't a security issue under Xen 5.1: two host CPUs stay limited to shallow C-states; no crash and no data (step 3).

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
| Cc | Anthony PERARD <email>, Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com> |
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

Why it isn't a security issue under Xen 5.1: only log formatting changes; no bytes move between logs (step 3).

Fix in words: keep the flag in `struct console`, next to `log_fd`, so each console of each domain has its own.

### N11 ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped

| | |
|---|---|
| Rows | O2 (recheck item 2) |
| Thread | new thread (never on xen-devel; reported to security@ on 16 Dec, acknowledged, public from the start) |
| To | xen-devel@lists.xenproject.org |
| Cc | Andrew Cooper <email>, Anthony PERARD <email>, Michal Orzel <email>, Jan Beulich <email>, Julien Grall <email>, "Roger Pau Monné" <email>, Stefano Stabellini <email>, Teddy Astie <email> |
| Code | `xen/common/ioreq.c`: `ioreq_server_alloc_pages()` frees the ioreq page when the bufioreq allocation fails, while the legacy GFN mapping stays |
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
| State | blocked on the orchestrator: retire JUDGE-QUEUE item XEN-U39-03-mail (security@, held) first; Qubes issue #11439 is already queued for closing |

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
| State | 5-04 ready; 5-05 blocked on the orchestrator: retire JUDGE-QUEUE item XEN-U39-05-mail (security@, held) first; Qubes issue #11436 is already queued for closing |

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
| Introduced by | 0dba393db073 ("x86/MSI-X: access MSI-X table only after having enabled MSI-X") |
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
| Code | `xen/arch/x86/hvm/dm.c` (`XEN_DMOP_inject_event`), with the SVM and VMX inject paths |
| Introduced by | 58cbc034dc62 ("dm_op: convert HVMOP_inject_trap and HVMOP_inject_msi") |
| Affected | 4.9.0 and later: stable-4.17 to stable-4.22, staging |
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7aa9765817721365bdbc62be77855b9d8e049244/proofs/xenproject__xen__hvm-s3-vioapic-dmop-hardening |
| State | ready for a writer |

Why it isn't a security issue under Xen 5.1: it needs a device model's privileges; a release build crashes only the target (steps 1 and 3).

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
| Proof | ready: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ae2035092bfd9ea28588eb89e33bb2ea83f8b09e/advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md |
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
| Code | `xen/drivers/passthrough/x86/hvm.c:422-462` `pt_irq_create_bind()`; `xen/arch/x86/hvm/irq.c` `__hvm_pci_intx_deassert()` has only an `ASSERT()` |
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

Each goes to `security@xenproject.org` alone, with no Cc. Each says in its first lines who the attacker is, what they control, which boundary they cross, the precondition and what was shown. It also says the finding is already public in our tracker and that we don't ask for an embargo.

| Report | Rows | State | Claim-bar gate before the writer |
|---|---|---|---|
| S1 32-bit PAE guest walk reads past the PDPT page | 57, 58 | in progress: XEN-X0020-MAIL-20261221 queued `XEN-X0020-mail`; mail judge running. No new lane | none (live, 3 of 3 boots) |
| S2 PV x87 store reaches the NULL `put_fpu` hook | 59 | proof page in progress under DOCS-PROOF-X0075-20261221; mail lane after it | none (live host crash) |
| S3 guest console output without rate limit (`vlapic_ipi()` WARN, compat `XENMEM_exchange` printk) | 60, 61 | gated | run the B1 unprivileged-guest test, or write it as source-verified (the printk was run from dom0 only) with exact steps. No host-stall claim. `vcpu_pause_nosync()` limits the WARN repeats, so no "per instruction" claim |
| S4 `vmx_vmenter_helper()` skips INVEPT with `vpid=0` | 62 | gated | one staging boot with `vpid=0`, or source-verified with exact steps. Introduced by 8eb223559992 |
| S5 `__do_iommu_page_fault()` reads one fault register past the array | 63 | writer may start | source-verified only; it depends on the register layout (fault records ending at the mapped page), which no real host was shown to have. Introduced by ccfe4e08455f ("Intel vt-d specific changes in arch/x86/hvm/vmx/vtd.") |
| S6 xenstored: stale permissions match a domain that reuses a dead domain's ID | 64 | writer may start | harness evidence only, said so. It is already public as RFC msg00882 `<email>`. Introduced by 496306324d8d (4.15.0+), and on 4.22 also cdbcfd5d0552 |
| S7 xenstored: transaction records of missing nodes aren't charged to the quota | 65 | writer may start; send with the item 23 follow-up | harness evidence only. Already public as RFC msg00880 `<email>`. Accounting since 0d4a8ec7a93f (4.17.0) |
| S8 libxenguest LZ4: guest kernel decoding in dom0 returns uninitialised heap and runs the decoder's bounds bugs | 68 + 31 | gated | userspace ASan check of `xg_dom_decompress_lz4.c` from stable-4.21 with a crafted image. Affects stable-4.17 to 4.21 only, because `Makefile.common:46` builds it for every x86 dom0 and it includes `xen/common/lz4/decompress.c`. 4.22 and staging use the system liblz4 (38492dc098a1) |

Moved out of security@ after checking the code: rows 66 (item 35: no harm path, model only, hold), 67 (s1-0009: `xdest_base` is never used after the load), 69 (`xc_inflate_buffer()` has no caller) and 70 (s1-0014: `elf_access_ok()` checks every access). All four are tracker notes now.

## Queue items that conflict with this plan

- `JUDGE-QUEUE/items/XEN-U39-03-mail.json` and `XEN-U39-05-mail.json` route items 5-03 and 5-05 to security@ (both held by the mail judge). Under Xen 5.1 step 1 and the 21 Dec decision they are public stub-domain bugs (N13, N14). The orchestrator should retire both items before N13 and N14 go out. Mailing the same finding to both channels would be a duplicate.
- `XEN-11325-RFC.json` is held as a security@ reply about item 1. T2 replaces any further mail about item 1. The security@ follow-up of 21 Dec 08:52 UTC was already sent.

## Qubes OS issues

Only security-sensitive Xen items keep a QubesOS/qubes-issues entry, to track the upstream fix: #11325 (item 1, `sec:high`), #11435 (item 2, `sec:mid`) and #11437 (item 4, `sec:mid`). No report in this plan opens a new Qubes issue. The closing of #11436 (5-05) and #11439 (5-03) is already queued (`CLOSE-XEN-11436`, `CLOSE-XEN-11439`).

## Send order and pacing

Security reports come first (Xen AGENTS.md rule 1): S1 (in progress), then S2 when its proof page is published, S6 and S7, S5, S8 after its container check, then S4 and S3 after their gates.

On xen-devel, start small, because Jan Beulich wrote on 14 Dec (msg00976) that the project still has to work out how it takes these contributions:

1. **Pilot, 2 mails:** N1 (MTRR save, proof ready, the first report in the new format) and T1 (DOMID_ANY, a 4.22 regression that stops xenstored, once its kit run is done). If T1 isn't ready, N1 goes alone. Then wait for a reaction. If nobody objects within a working week, go on.
2. **Wave 2, live-proven bugs:** T2, N11, T3, N12, N5. Then N13 and N14 once the two security@ items are retired, and N4 after its proof.
3. **Wave 3:** N2, N3, N8, N9, N10, N15, N17, N18, N19.
4. **Wave 4, emulated or source-only:** N6, N7, N16.

Within a wave, send at most two or three mails to the same maintainers at once. Stop the next wave whenever a maintainer asks us to slow down or to change the format. Answers to maintainers in any of these threads go first, as `"priority": "maintainer"` items.
