# Summary — Chunk X43-0015 (`xen/arch/x86/hvm/emulate.c:1467-2919`)

Tree reviewed: `r43` (`Xen 4.19.6` + `qubes-vmm-xen` `release4.3` rel 9, including patch `0301` at line 2886; release build `# CONFIG_DEBUG is not set`).

## Counts

- functions: 38
- clean: 23
- lead: 4
- unreachable: 11 (10 `hvmemul_*_discard` callbacks and `hvmemul_rep_outs_set_context`, all reachable only via dom0-configured `vm_event` introspection, off under Qubes defaults)
- not-built: 0

`ledger_check.py X43-0015 LEDGER.tsv`: `OK X43-0015 rows=38` (exit 0).
`LEDGER.times`: 38 rows in chunk source order (`2026-12-21T05:02:11Z` to `2026-12-21T05:19:27Z`, 22 distinct UTC timestamps).

## Leads by Confidence

### High defect confidence

1. **X43-0015-01** (`xen/arch/x86/hvm/emulate.c:2123`, `hvmemul_rep_stos`): defect `high`, trigger under Qubes defaults `medium`.
   - `CLZERO` (`0f01.c:235`) calls `ops->rep_stos` without clearing `EFLAGS.DF`, causing `hvmemul_rep_stos` + `hvmemul_virtual_to_linear` to apply reverse-string semantics (debug-build `ASSERT` panic at `emulate.c:971` when `base < 56`; release-build backwards zeroing within guest memory/MMIO on AMD hosts). Present in `r43`, `r44`, and upstream `dev-qubes`; already tracked in `work/XV-004/VERIFY.md` (`X44-0032-01`) and `work/XF44-0072/FINDINGS.md` (`X44-0072-01`).
2. **X43-0015-04** (`xen/arch/x86/hvm/emulate.c:2886`, `hvm_emulate_one_mmio`, Qubes patch `0301`): defect `high`, trigger under Qubes defaults `low`.
   - Qubes R4.3 patch `0301` routes HVM subpage-RO MMIO writes through `hvm_emulate_one_mmio()` without `npfec.gla_valid` or segment-base translation (always `gla = ~0UL` on AMD SVM at `svm.c:1617`, crashing normal writes and allowing a 1-byte `[FS:~0UL]` bypass of `subpage_mmio_write_accept`) and invokes `subpage_mmio_write_emulate()` (`mm.c:5191-5200`), which omits `+ offset` and writes every allowed subpage store to page offset `0` (overwriting Xen-protected RO MMIO when offset `0` is RO). Requires opt-in `dbgp=xhci,share=yes` (not security supported). Fixed upstream by `8f36bde2b2a1` (absent in `r44`); already documented in tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` (`C-01`) and `proofs/QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm/README.md`.
3. **X43-0015-03** (`xen/arch/x86/hvm/emulate.c:2462`, `hvmemul_cache_op`): defect `high`, trigger under Qubes defaults `low`.
   - On `hvmemul_virtual_to_linear()` failure (`X86EMUL_EXCEPTION` with `ctxt->event_pending = true`), line 2462 breaks and falls through to `return X86EMUL_OKAY;` (2503), violating `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` at `x86_emulate.c:8741` (debug panic; silent exception drop on release). Requires passthrough domain (`cache_flush_permitted`) and a `validate == NULL` emulation path (`unrestricted_guest=0`, `vm_event`, or `hvm_fep`). Present in `r43`, `r44`, and `dev-qubes`; already tracked in `work/XV-004/VERIFY.md` (`X44-0032-03`).

### Medium defect confidence

4. **X43-0015-02** (`xen/arch/x86/hvm/emulate.c:2311`, `hvmemul_read_cr`): defect `medium`, trigger under Qubes defaults `low`.
   - Indexes `curr->arch.hvm.guest_cr[reg]` directly with guest-controlled `reg` (0..23) without `array_access_nospec()`, unlike `hvm_mov_from_cr()` (`hvm.c:2236`). Variant noted in `xen/arch/x86/pv/emul-priv-op.c:761` (`read_cr`). Present in `r43`, `r44`, and `dev-qubes`; already tracked in `work/XV-004/VERIFY.md` (`X44-0032-02`).

## Additional Observation (Non-Lead)

- `hvmemul_write_cr()` case 2 (`emulate.c:2345`) updates `curr->arch.hvm.guest_cr[2]` without calling `hvm_update_guest_cr(curr, 2)` (`vmcb_set_cr2` on AMD SVM), a guest-self architectural bug already fixed upstream in `dev-qubes` commit `e4d90abb26` (`xen/x86/hvm: Propagate emulated CR2 writes to the VMCB`).

## Model Record (from Session Transcript)

- Session transcript (`PI_SESSION_FILE`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); no refusal fallback occurred.
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: source-order review of all 38 functions, `LEDGER.tsv` / `LEDGER.times`, bug-class checklist `CHECKLIST.md`, `r44` / `dev-qubes` / tracker / `xenidx.py` duplicate and variant verification, `FINDINGS.md`, `SUMMARY.md`, and `ledger_check.py` verification. No fix code, patches, or public submissions were written.
