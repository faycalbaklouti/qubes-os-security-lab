# Summary — XF44-0032 (Chunk X44-0032: `xen/arch/x86/hvm/emulate.c:1474-2946`)

## Counts
- Total functions: 39
- clean: 24
- lead: 3
- unreachable: 12
- not-built: 0
- `ledger_check.py`: `OK X44-0032 rows=39`

## Leads by Confidence

### Defect: high | Trigger under Qubes defaults: low
- **X44-0032-01** (`xen/arch/x86/hvm/emulate.c:2129`, `hvmemul_rep_stos`): Unconditionally honors guest `EFLAGS.DF` when invoked by `x86emul_0f01` for `CLZERO` (`0f01.c:236`). Trips `ASSERT(offset >= ((reps - 1) * bytes_per_rep))` at `emulate.c:993` on debug builds with `DF=1` and `RAX=0`; causes backward zeroing and unsigned underflow of guest addresses on Qubes release builds (`CONFIG_DEBUG` off) on AMD hosts with `X86_FEATURE_CLZERO`. Present in `r43` and newest upstream `QubesOS/xen` (`119f9b8f47`).
- **X44-0032-03** (`xen/arch/x86/hvm/emulate.c:2469`, `hvmemul_cache_op`): Breaks and returns `X86EMUL_OKAY` when `hvmemul_virtual_to_linear()` returns `X86EMUL_EXCEPTION` (having set `ctxt->event_pending = true`), violating `ASSERT(ctxt->event_pending == (rc == X86EMUL_EXCEPTION))` (`x86_emulate.c:8692`) on debug builds and swallowing `#GP`/`#SS` (plus leaving stale `event_pending` in `vmx_realmode`) on release builds. Requires `cache_flush_permitted` (driver domain such as `sys-net`/`sys-usb`) and an unfiltered emulation path (`vmx_realmode` with `unrestricted_guest=0`, `hvm_fep`, or `vm_event`). Present in `r43` and newest upstream `QubesOS/xen` (`119f9b8f47`).

### Defect: medium | Trigger under Qubes defaults: low
- **X44-0032-02** (`xen/arch/x86/hvm/emulate.c:2317`, `hvmemul_read_cr`): Indexes `curr->arch.hvm.guest_cr[reg]` with guest-controlled `reg` (`0..15`/`0..23`) without `array_access_nospec()`, unlike `hvm_mov_from_cr()` (`hvm.c:2237`, hardened in commit `f178a00c3017`). Reachable on AMD SVM via a multi-vCPU race on an un-cached non-`MOV` CR0 exit (`CLTS`/`SMSW`/`LMSW` with `mov_insn == 0` -> `hvm_emulate_one_insn(x86_insn_is_cr_access)`). Present in `r43` and newest upstream `QubesOS/xen` (`119f9b8f47`). (Sibling variant noted outside this chunk in `xen/arch/x86/pv/emul-priv-op.c:766`.)

## Scope Notes
- `scope.tsv` class `G` holds for the core HVM/PVH emulation callbacks, `_hvm_emulate_one`, `hvm_emulate_one`, and `hvm_emulate_init_once`.
- Twelve functions are `unreachable` under Qubes defaults because `CONFIG_VM_EVENT` monitor rings require `XSM_PRIV` (`XEN_DOMCTL_vm_event_op`, dom0-only).
- `hvmemul_cache_op` is gated by `cache_flush_permitted(current->domain)` (driver domains with PCI/IOMEM/IOPORT passthrough or dom0).
- Non-security guest-only defect noted in `hvmemul_write_cr` (`case 2`, line 2351, missing `hvm_update_guest_cr(curr, 2)` on SVM) is already fixed upstream in commit `e4d90abb26`.

## Models Used (from session transcript)
- Source review, caller/input tracing, bug-class pass, duplicate/r43/variant checks, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session `01a295f3-f8f1-7dc4-9882-e1ff3307bafa`, no refusal fallbacks).
- No submitted fix code, public prose, or queue items were written (defensive source-review lane only).
