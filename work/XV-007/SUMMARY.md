# XV-007 summary

I verified all 38 leads raised by `XF44-0058` through `XF44-0067` from source (`r44`, `r43`, `QubesOS/xen` `dev-qubes` `119f9b8f47`, upstream `xen.git` `staging` `4d908c5ec8` and `stable-4.22` `59e7e39179`): **5 `needs-lab`**, **0 `confirmed-source`**, **26 `code-note`**, **7 `duplicate`**, and **0 `refuted`**. All 30 reproducibly sampled clean rows hold up (30/30 agree), all 10 ledgers pass `ledger_check.py`, all 10 `LEDGER.times` files span their sessions (2m56s–25m04s), and **0 lanes need a redo**. Three new variant locations (`V-007-01`..`V-007-03`, including 1 `needs-lab` and 2 `code-note`) were found from 106 `xenidx.py` searches and documented in `VARIANTS.md`.

**Important model-family notice (from `out.jsonl`):** This lane started on `anthropic/claude-opus-5-5` (9 tool turns during setup, reviewer-file copying, and initial trace of `X44-0058-01`), which was declined by Anthropic safeguards on turn 10 (`stopReason=error`). The refusal fallback reran the turn on `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`), which performed all 38 lead verifications, all 106 `xenidx.py` variant runs, all 30 clean-row spot checks, ledger/time audits, and all deliverable drafts. Because finder lanes `XF44-0058`..`XF44-0067` also ran on `ai-gateway/gemini/gemini-4-neon`, this pass is a fresh independent same-family source review (reading only the finder `## LEAD` headers, not their bodies), **not** cross-family verification; any lead forwarded to lab verification, patching, or upstream reporting still needs cross-family review.

## Per-step model disclosure

- Setup, input copying from `aws`, and initial trace of `X44-0058-01`: `anthropic/claude-opus-5-5` (declined on turn 10)
- Independent source verification of all 38 leads (`VERIFY.md`), variant searches and analysis (`VARIANTS.md`, `xenidx-runs.txt`), 30 clean-row spot checks (`SPOTCHECK.tsv`), `ledger_check.py` / `LEDGER.times` audits (`REDO.tsv`), and summary (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`)

## Verdicts (38 leads)

| Verdict | Count | Leads |
|---|---:|---|
| refuted | 0 | |
| code-note | 26 | X44-0058-02, X44-0060-02, X44-0061-02, X44-0062-01..07, X44-0063-02..13, X44-0064-06, X44-0065-01, X44-0067-01, X44-0067-02 |
| needs-lab | 5 | X44-0059-01, X44-0060-01, X44-0064-02, X44-0064-04, X44-0064-05 |
| confirmed-source | 0 | |
| duplicate | 7 | X44-0058-01 (XV-003 X44-0021-01), X44-0061-01 (X44-0060-01), X44-0063-01 (X44-0062-05), X44-0064-01 (tracker advisory 45 Patch 0001), X44-0064-03 (tracker advisory 45 Patch 0004), X44-0064-07 (tracker `hpet-isr-race` / upstream `ad987b59ba`), X44-0066-01 (XV-002 X44-0020-01) |

| Lane | Chunk | Leads | Result |
|---|---|---:|---|
| XF44-0058 | X44-0058 | 2 | 1 duplicate (`X44-0021-01`), 1 code-note |
| XF44-0059 | X44-0059 | 1 | 1 needs-lab (`X44-0059-01`) |
| XF44-0060 | X44-0060 | 2 | 1 needs-lab (`X44-0060-01`), 1 code-note |
| XF44-0061 | X44-0061 | 2 | 1 duplicate (`X44-0060-01`), 1 code-note |
| XF44-0062 | X44-0062 | 7 | 7 code-note (nested VMX off by default) |
| XF44-0063 | X44-0063 | 13 | 1 duplicate (`X44-0062-05`), 12 code-note (nested VMX off by default) |
| XF44-0064 | X44-0064 | 7 | 3 needs-lab (`02`, `04`, `05`), 1 code-note (`06`), 3 duplicate (`01`, `03`, `07`) |
| XF44-0065 | X44-0065 | 1 | 1 code-note (`X44-0065-01`) |
| XF44-0066 | X44-0066 | 1 | 1 duplicate (`XV-002 X44-0020-01`) |
| XF44-0067 | X44-0067 | 2 | 2 code-note (`X44-0067-01`, `X44-0067-02`) |

## Key `needs-lab` leads (5 leads + 1 variant)

- **`X44-0059-01` (`xen/arch/x86/hvm/vmx/vmx.c:1641`)**: 64-bit CR3 in `hap_update_paging_modes()` vs 32-bit truncation in `vmx_load_pdptrs()` lets an Intel VMX HVM/PVH guest with PoD pages (`maxmem > memory` without memory hotplug) trigger `pod_lock(48)` under `paging_lock(64)`, hitting release-build `mm-locks.h:68` `BUG()`.
- **`X44-0060-01` (`xen/arch/x86/hvm/vmx/vmx.c:3209`, dup `X44-0061-01` at `4562`)**: Unvalidated `insn_len=0` in `XEN_DMOP_inject_event` from a stub domain (`sw_int`/`sw_exc` to a 32-bit IDT task gate) can reach release-build `BUG_ON(len < 1)` in `get_instruction_length()` on Intel CPUs supporting zero-length event injection.
- **`X44-0064-02` (`xen/arch/x86/hvm/vpic.c:491`) & variant `V-007-01` (`xen/arch/x86/hvm/vioapic.c:652`)**: `hvm_s3_suspend()` (reachable by a 1-vCPU stub domain via `HVM_PARAM_ACPI_S_STATE=3`) calls `vpic_reset()` and `vioapic_reset()` without `d->arch.hvm.irq_lock` before stopping timers (and `rtc_reset()` never stops RTC update/alarm timers), allowing concurrent `rtc_update_irq()` to corrupt `d->arch.hvm.irq` via `(--vpic)->irr |= 4` or dereference NULL `vioapic->domain`.
- **`X44-0064-04` (`xen/arch/x86/hvm/vpt.c:628`)**: AB-BA spinlock deadlock between `d->arch.hvm.irq_lock` and `vrtc.lock` / `vhpet.lock` (`vioapic_write_redirent` -> `vlapic_adjust_i8259_target` -> `pt_adjust_global_vcpu_target` vs `rtc_ioport_read`/`rtc_update_irq`/`hpet_write` -> `hvm_isa_irq_*`/`hvm_ioapic_deassert`), reachable from any 2-vCPU HVM qube (`sys-net`, `sys-usb`).
- **`X44-0064-05` (`xen/arch/x86/hvm/vpt.c:571`)**: `destroy_periodic_time()` unlocks `pt_lock` before `kill_timer()`, allowing `pt_timer_fn()` + `pt_may_unmask_irq()` -> `pt_resume()` to re-add `pt` to `tm_list` before `create_periodic_time()` calls `list_add()` unconditionally, creating a `tm_list` cycle and infinite spin under `tm_lock` from any 2-vCPU HVM qube.

## Variants (`VARIANTS.md`)

| Variant | Location | Verdict | Summary |
|---|---|---|---|
| V-007-01 | `xen/arch/x86/hvm/vioapic.c:652` (+ `hpet.c:779`) | needs-lab | Lockless `vioapic_reset()`/`hpet_reset()` during `hvm_s3_suspend()` race with active RTC timers (NULL `vioapic->domain`) |
| V-007-02 | `xen/arch/x86/xstate.c:396` | code-note | `xrstor()` `#GP` retry skips AMD `cpu_bug_fpu_ptrs` clear (requires 2+-vCPU PV64 guest or dom0 restore) |
| V-007-03 | `xen/arch/x86/hvm/svm/svm.c:2291` | code-note | `svm_invlpga_intercept()` passes zero ASID (`nv_n2asid`/`n1asid`) when nested SVM or `asid=0` is used |

## Sample agreement, ledger gate, and `LEDGER.times`

Clean rows were sampled reproducibly with `shuf -n 3 --random-source=<(yes 007)` from each reviewer's `LEDGER.tsv`. Agreement: **30/30 (100%)**. All 10 ledgers passed `ledger_check.py`. Note that `XF44-0058`, `XF44-0059`, `XF44-0062`, `XF44-0063`, `XF44-0066`, and `XF44-0067` appended rows in multi-function per-section batches across 4.9m–16.1m (6–16 distinct timestamps), while `XF44-0060`, `XF44-0061`, `XF44-0064`, and `XF44-0065` logged per function; all 10 span multi-minute reading sessions (`XF44-0061` has only 6 functions in 2m56s, one timestamp per function) and every sampled row held up, so **0 lanes** were added to `REDO.tsv`.

| Lane | Clean rows | Sampled | Agree | Gate (`ledger_check.py`) | `LEDGER.times` span (UTC) | `LEDGER.tsv` sha256 |
|---|---:|---|---:|---|---|---|
| XF44-0058 | 22 | `vmx_get_guest_pat`, `_vmx_get_cpl`, `vmx_ctxt_switch_to` | 3/3 | OK X44-0058 rows=47 | 00:53:27 -> 01:02:00 (47 lines, 8m33s) | `89d513f85fc2fd0fe52a1a427dca9a557f3489ace75bb7a156c9b8cc653c4cdb` |
| XF44-0059 | 23 | `vmx_sync_pir_to_irr`, `__vmx_deliver_posted_interrupt`, `vmx_set_reg` | 3/3 | OK X44-0059 rows=43 | 00:59:55 -> 01:15:59 (43 lines, 16m04s) | `e8ffcb8227d20f62f25b5135c234e42f9d295ddfb99cbb16791061c5b3ff729d` |
| XF44-0060 | 22 | `undo_nmis_unblocked_by_iret`, `vmx_idtv_reinject`, `vmx_handle_eoi_write` | 3/3 | OK X44-0060 rows=33 | 00:59:09 -> 01:24:13 (33 lines, 25m04s) | `d3e7839b0329961a98e8b6c157b54cc18a1215921698744284c2029538f6eb12` |
| XF44-0061 | 4 | `ler_to_fixup`, `sign_extend_msr`, `lbr_fixup` | 3/3 | OK X44-0061 rows=6 | 01:04:34 -> 01:07:30 (6 lines, 2m56s) | `413a16236b7f440a87f7cc91cfbd9a667e1dd8c2f33f2503b43f8836b3b4cb01` |
| XF44-0062 | 5 | `unmap_io_bitmap`, `nvmx_domain_relinquish_resources`, `nvmx_eptp_update` | 3/3 | OK X44-0062 rows=71 | 00:59:04 -> 01:06:45 (71 lines, 7m41s) | `dec7553376cb048fceac183f57509d7f90f739a336b644c34dd21a46edf4efa5` |
| XF44-0063 | 9 | `nvmx_handle_invvpid`, `nvmx_set_cr_read_shadow`, `clear_vvmcs_launched` | 3/3 | OK X44-0063 rows=23 | 01:03:49 -> 01:08:43 (23 lines, 4m54s) | `6d811a28917fa81064b0f36be50e45c7df889e0e42c50c33ec9eb2ce267c2e48` |
| XF44-0064 | 29 | `pt_may_unmask_irq`, `pt_vcpu_unlock`, `pt_migrate` | 3/3 | OK X44-0064 rows=44 | 01:03:32 -> 01:23:28 (44 lines, 19m56s) | `b5d316c6072a8645d06c5b67e001918a61fbf768e8e21bab26778fcaae785c7e` |
| XF44-0065 | 7 | `vcpu_restore_fpu`, `fpu_xsave`, `vcpu_reset_fpu` | 3/3 | OK X44-0065 rows=10 | 01:02:47 -> 01:11:27 (10 lines, 8m40s) | `d98c131548d43b0b78026a30534c9deb531ca6672a27ad4fe8e5ee2c4a3ed36f` |
| XF44-0066 | 31 | `guest_can_use_l2_superpages`, `guest_walk_to_page_order`, `guest_l1e_rsvd_bits` | 3/3 | OK X44-0066 rows=43 | 01:04:20 -> 01:18:13 (43 lines, 13m53s) | `663c4b64131231540f64963f2f91bb43d2333e31f3b1059167efc586c7336c90` |
| XF44-0067 | 27 | `hvm_invlpg`, `hvm_inject_page_fault`, `nestedhvm_set_cr` | 3/3 | OK X44-0067 rows=76 | 01:03:08 -> 01:09:27 (76 lines, 6m19s) | `d9281fffcd698339fe6b1d1b2666f399e14cf451f9a557da39ce7eb97921c31f` |
