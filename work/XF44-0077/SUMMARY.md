# Summary: XF44-0077 (`X44-0077`)

- **Chunk:** `X44-0077` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/arch/x86/x86_emulate/x86_emulate.c:1-1235`
- **Deliverable directory on `aws`:** `/srv/qubes-lab/runs/completion-20261212/XF44-0077/`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 22 |
| `clean` | 21 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0077 LEDGER.tsv` -> `OK X44-0077 rows=22` (22 strictly sequential entries in `LEDGER.times`).

## Reachability Note (`scope.tsv`)

`scope.tsv` lists `xen/arch/x86/x86_emulate/x86_emulate.c` as reached by HVM/PVH qubes, omitting PV64 callers. In `r44`, PV64 guests (including every Qubes OS HVM qube's PV64 Linux stub domain `<vm>-dm`) also reach `x86_emulate()` via `pv_emulate_privileged_op` (`xen/arch/x86/pv/emul-priv-op.c:1393`) and `ptwr_do_page_fault` (`xen/arch/x86/pv/ro-page-fault.c:287`), and dom0 additionally reaches it via `mmio_ro_do_page_fault` (`ro-page-fault.c:408,412`).

## Leads by Confidence

### High defect / Medium Qubes-default trigger

- **`LEAD X44-0077-01`** — `xen/arch/x86/x86_emulate/x86_emulate.c:493` (`put_fpu` + `get_fpu` in `private.h:768` + `x86emul_get_fpu` at `x86_emulate.c:353,390`):
  - `get_fpu(X86EMUL_FPU_fpu)` assigns `fpu_type = X86EMUL_FPU_fpu` before `x86emul_get_fpu()` checks `ops->get_fpu` / `ops->put_fpu`. When `x86emul_get_fpu()` fails on an `x86_emulate_ops` table with `.get_fpu = NULL` and `.put_fpu = NULL`, `x86_emulate()` jumps to `done:` (`8372`) and calls `put_fpu(X86EMUL_FPU_fpu, false, state, ctxt, ops)`, which enters `else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )` (`437`) and unconditionally calls `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` at line `493`.
  - **Consequence 1 (`shown`):** On PV64 `ptwr_do_page_fault()` (`ptwr_emulate_ops`), `pv_emul_is_mem_write` -> `x86_insn_is_mem_write()` (`util.c:201-241`) accepts 18 x87 FPU memory-store encodings (`0xd9 /2,/3,/6,/7`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3,/6,/7`, `0xdf /1,/2,/3,/6,/7`), reaching `put_fpu()` line `493` with `ops->put_fpu == NULL` -> Ring-0 NULL function pointer call -> immediate Xen host panic (while holding `page_lock(page)`). Linux PV64 enables `VMASST_TYPE_writable_pagetables` at boot (`arch/x86/xen/setup.c:1032`) and Qubes runs PV64 Linux stub domains (`*-dm`) by default for every HVM qube (`sys-net`, `sys-usb`, etc.); triggering requires PV64 guest kernel mode (`guest_kernel_mode(v, regs)`).
  - **Consequence 2 (`shown`):** On HVM/PVH (`hvm_emulate_ops`), `#NM` in `x86emul_get_fpu` or pre-stub failure (`ops->read` `#PF`) in `x86emul_fpu` still enters `put_fpu()` lines `437-493`, overwriting guest `FIP`/`FDP`/`FOP` with the faulting instruction's pointers/opcode.
  - **Status across trees:** Present identically in `r43` (Xen 4.19.6-9), `r44` (Xen 4.22.0-1), and newest upstream Xen (`119f9b8f47`, Xen 4.23-unstable). Not present in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.

## Models Used (from session transcript)

- **All steps** (sequential source review of all 22 functions, ledger recording, bug-class pass `a`-`l`, duplicate/variant analysis, Qubes-default verification, and writing internal lane artifacts `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`, 100% of assistant turns; no refusal fallbacks). No submitted code or public prose was written.
