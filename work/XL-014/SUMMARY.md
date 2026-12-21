# XL-014 summary

Live-lab verification of `XV-014` `needs-lab` lead `X44-0134-01` (`xen/common/page_alloc.c:1106` in `r44`, `:1045` in `r43`) and its duplicate lead `X44-0137-02` (`xen/include/xen/mm.h:606`, treated as one per `R/XV-014/VERIFY.md`). No fix code was written, nothing was queued in `JUDGE-QUEUE`, and all lab VMs started by this lane were stopped and removed.

| Lead | Verdict | Summary of evidence |
|---|---|---|
| `X44-0134-01` (with duplicate `X44-0137-02`) | `reproduced` | Reproduced 3/3 on both `xen44` (`r44`, Xen 4.22.0-1 release) and `xen43` (`r43`, Xen 4.19.6-9 release) with read-only diagnostic instrumentation (no fix, no exploit code). Across 181 deferred `populate_physmap()` calls on `xen44` (458,752 pages, 392,770 with `u.free.need_tlbflush == 1` pre-reset) and 173 deferred calls on `xen43` (458,752 pages, 393,431 pre-reset), `init_free_page_fields()` cleared every flag (`noflush_post_need = 0`), `populate_physmap()` saw `pop_deferred_saw_need = 0`, and `filtered_flush_tlb_mask()` ran `0` times. With a benign live PV64 domain (`xl014-balloon`) on dedicated pCPU 1 releasing 512 unused frames (`0x27b400..0x27b5ff`) during concurrent `test-hvm64-example` creation, Xen's own `tlbflush_filter()` returned non-empty `filter_mask=0x2` on exact reallocated MFNs 3/3 on both trees (`+45` pending pages/run on `r44`; `+21` pending pages/run on `r43`) while `populate_physmap()` executed `0` flushes. Normal-use checks (`test-pv64-example`, `test-hvm64-example`, and post-creation `XENMEM_populate_physmap` with `creation_finished == 1`) passed 3/3 and triggered `filtered_flush_tlb_mask()` (`normal_flushes_active = 3` on both trees). Shipped Fedora 41 `build-r44` and `build-r43` `xen-syms` disassembly confirmed the identical zero-before-read machine code. |

## Notes for the orchestrator

- **Relationship to XSA-511 (`ed7e656e6c18`, CVE-2026-79603):** Upstream Xen removed `MEMF_no_tlbflush` and moved `accumulate_tlbflush()` + `filtered_flush_tlb_mask()` unconditionally into `alloc_heap_pages()` in `ed7e656e6c18` (present in `staging`, `stable-4.22` `7c95e794d9`, `stable-4.19` `6dd278418c`, and `dev-qubes`, absent in `r44` `4.22.0-1` and `r43` `4.19.6-9`). Because XSA-511's advisory described only `xsm=silo scrub-domheap`, Qubes OS marked it inapplicable and omitted it from R4.3 `4.19.6-9` (verified live on `perf2bm`). These lab results confirm that on default Qubes release builds (`CONFIG_DEBUG=n`, no `xsm=silo`, no `scrub-domheap`), `populate_physmap()`'s deferred TLB-flush path is completely dead on both `r43` and `r44`, skipping required `tlbflush_filter()` shootdowns whenever a live PV64 domain retains its pCPU while dom0 populates a new domain.
- **Duplicate check:** Checked `/srv/qubes-lab/tracker/docs/submissions.md` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}/` on `aws` for `MEMF_no_tlbflush`, `XSA-511`, `xsa511`, `init_free_page_fields`, `need_tlbflush`, `X44-0134-01`, and `X44-0137-02`: no existing submissions or queue items found.
- **Artifacts in `R/XL-014/` on `aws`:**
  - `LAB.md`, `SUMMARY.md`, `STATUS`
  - `scripts/xl014-diag-r44.patch`, `scripts/xl014-diag-r43.patch`, `scripts/xl014-balloon/{Makefile,main.c}`, `scripts/run-xl014-test.sh`
  - `logs/xen44-release-live.log`, `logs/xen43-release-live.log`, `logs/xen44-serial.log`, `logs/xen43-serial.log`, `logs/codegen-shipped-xen-syms.log`, `logs/baremetal-r43-version-check.log`, `logs/cleanup.log`

## Lab resources and cleanup

- Created and removed on `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `0`): `xenlab` VMs `XL-014-r44` (`xen44` release) and `XL-014-r43` (`xen43` release). Both were stopped with `xenlab stop`, deleting their `disk.qcow2` overlays (`xenlab list` reports `running 0/8; MemAvailable 73 GB`, archived in `logs/cleanup.log`).
- Bare-metal hosts (`perf2bm`, `perf3bm`): read-only `rpm -q`, `xl info`, `boot_id`, and KSM checks only; `/root/e2e/LOCK` was never taken and no host state was changed.

## Model record (from session transcript `PI_SESSION_FILE`)

| Step | Model |
|---|---|
| Reading `XV-014/VERIFY.md`, `VARIANTS.md`, `XF44-0134/FINDINGS.md`, `XF44-0137/FINDINGS.md`, and `r44`/`r43` source (`page_alloc.c`, `memory.c`, `asm/mm.h`, `xen/mm.h`, `flushtlb.h`); shipped Fedora 41 `xen-syms` disassembly and bare-metal version/KSM checks | `ai-gateway/gemini/gemini-4-neon` |
| Writing read-only diagnostic instrumentation patches (`xl014-diag-{r44,r43}.patch`), benign PV64 ballooning XTF fixture (`xl014-balloon`), and test runner (`run-xl014-test.sh`) | `ai-gateway/gemini/gemini-4-neon` |
| Running live 3-iteration tests and normal-use checks on `XL-014-r44` (`xen44` release) and `XL-014-r43` (`xen43` release), VM cleanup, and writing `LAB.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` |

No refusal fallbacks or errored assistant turns occurred in this session (verified from `PI_SESSION_FILE`). Second-family check: `XV-014` ran on `anthropic/claude-opus-5-5`, while all steps of `XL-014` ran on `ai-gateway/gemini/gemini-4-neon`.
