# Summary — XF44-0075 (Chunk X44-0075)

Chunk: `X44-0075` | tree `r44` | class `G` (`G02 HVM emulation`) | 1,347 lines | 12 functions
Files:
- `xen/arch/x86/x86_emulate/fpu.c:1-489` (2 functions)
- `xen/arch/x86/x86_emulate/private.h:1-858` (10 functions)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 12 |
| `clean` | 10 |
| `lead` | 2 (`fpu_check_write`, `x86emul_fpu`; note `X44-0075-01` originates in macro `get_fpu()` in `private.h:768` called by `x86emul_fpu()`) |
| `unreachable` | 0 |
| `not-built` | 0 |

`ledger_check.py X44-0075 LEDGER.tsv`: `OK X44-0075 rows=12` (exit 0).
`LEDGER.times` records incremental per-function UTC timestamps in source order across all 12 functions.

## Reachability Note Correction (`scope.tsv`)

`scope.tsv` describes both files as HVM/PVH emulation only. In fact, PV64 domains (including Qubes PV64 Linux stub domains such as `sys-net-dm` and `sys-usb-dm`) also reach `x86emul_fpu()` and `private.h` helpers via `fixup_page_fault()` -> `pv_ro_page_fault()` -> `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:287`) when `VMASST_TYPE_writable_pagetables` is enabled via `do_vm_assist()`, because `x86_insn_is_mem_write()` returns `true` for memory-writing x87 instructions (`0xd9/0xdb/0xdd/0xdf`).

## Leads by Confidence

### High defect confidence
1. **X44-0075-01** (`xen/arch/x86/x86_emulate/private.h:768`, `defect: high`, `trigger under Qubes defaults: medium`): `get_fpu()` eagerly assigns `fpu_type = (type)` before `x86emul_get_fpu()` checks `ops->get_fpu` / `ops->put_fpu`. From a PV64 guest kernel with `VMASST_TYPE_writable_pagetables` enabled (e.g., a compromised Qubes PV64 stubdom with kernel execution, or any PV64 guest), executing a memory-writing x87 FPU instruction (`0xd9 /2,/3,/6,/7`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3,/6,/7`, `0xdf /1,/2,/3,/6,/7`) against a read-only L1 pagetable enters `ptwr_do_page_fault()` (`ptwr_emulate_ops`, where `ops->get_fpu == NULL` and `ops->put_fpu == NULL`), leaves `fpu_type == X86EMUL_FPU_fpu` and `s->fpu_ctrl == false`, and reaches `put_fpu()` (`x86_emulate.c:493`), which unconditionally calls `ops->put_fpu(...)` -> **Ring 0 NULL function pointer call (host panic / DoS)**. Also overwrites HVM/PVH guest `FIP`/`FDP`/`FOP` when `get_fpu(X86EMUL_FPU_fpu)` faults with `#NM` (`CR0.EM`/`CR0.TS`). Present identically in `r43` and latest upstream `xen` (`119f9b8f47`); regression from commit `abf5fb62f7`.
2. **X44-0075-02** (`xen/arch/x86/x86_emulate/fpu.c:434`, `defect: high`, `trigger under Qubes defaults: low`): `case 0xdf:` -> `case 0xe0:` (`fnstsw %ax`) passes `b = 0xdf` and `s->modrm_reg & 7 = 4` into `emulate_fpu_insn_memdst()`, emitting `df 20` (**`fbld (%rax)`**) instead of `dd 38` (`fnstsw (%rax)`). This reads 10 bytes across the 8-byte `dst->val` into `dst->orig_val` (zero-initialized inside `struct operand`), pushes `0.0` onto the guest x87 stack, clobbers guest `%ax` with `0`, and can spuriously raise `#MF`/`#IS`. Not reachable via MMIO under Qubes defaults (`x86_insn_is_mem_access()` returns `false`); reachable via `vmx_realmode`, `hvm_fep`, or `vm_event`. Present identically in `r43` and latest upstream `xen` (`119f9b8f47`); regression from commit `3f9b01d651`.

### Medium defect confidence
3. **X44-0075-03** (`xen/arch/x86/x86_emulate/fpu.c:486`, `defect: medium`, `trigger under Qubes defaults: low`): `emulation_stub_failure:` in `x86emul_fpu()` returns `X86EMUL_stub_failure` without calling `put_stub(stub)` (previously noted as a debug-only mapcache leak), and routes to `x86_emulate.c:8378` where `x86_emulate()`'s separate local `stub.func` is `NULL`. On any non-`#MF`/`#XM` stub exception when `guest_loglvl` permits `XENLOG_INFO` (non-default on Qubes release builds, where `XENLOG_GUEST_UPPER_THRESHOLD == 2` filters `INFO`), `x86_emulate.c:8391-8392` passes `NULL` to `%15ph` (`vsprintf.c:377`), causing a hypervisor NULL read panic. Same pattern exists in `x86_emul_rmw()` (`x86_emulate.c:8615`). Present identically in `r43` and latest upstream `xen` (`119f9b8f47`).
4. **X44-0075-04** (`xen/arch/x86/x86_emulate/fpu.c:295`, `defect: medium`, `trigger under Qubes defaults: high` [guest-self-only correctness bug]): `fpu_memdst80` (`fstp m80fp` / `fbstp m80dec`) executes the stack-popping stub and invokes `ops->write()` inline without setting `dst->type = OP_MEM`. When `ops->write()` fails (`X86EMUL_RETRY` on MMIO or `#PF`), `x86_emulate.c:8372` computes `failed_late == false` and skips FPU backout (`vcpu_restore_fpu`), leaving the guest's x87 stack popped and corrupting state across MMIO retry or page fault. Similarly, `fldenv`/`fnstenv`/`frstor`/`fnsave` set `s->fpu_ctrl = true` only after `ops->blk()` succeeds. Guest-only correctness defect (no host security impact). Present identically in `r43` and latest upstream `xen` (`119f9b8f47`).

### Low defect confidence
5. **X44-0075-05** (`xen/arch/x86/x86_emulate/fpu.c:28`, `defect: low`, `trigger under Qubes defaults: unknown`): `fpu_check_write()` uses non-`volatile` `asm ( "fnstsw %0" : "=am" (fsw) )` with zero inputs, allowing compiler hoisting/CSE across FPU stub execution (demonstrated with GCC 13.3 `-O2` in a loop). Similar omissions exist in `hvmemul_get_fpu()` (`hvm/emulate.c:2535`), `blk.c:168,170`, and `x86_emulate.c:8203`. Guest-only impact if triggered. Present identically in `r43` and latest upstream `xen` (`119f9b8f47`).

## Model Record

- Session model (verified from transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0075--/2026-12-21T01-06-28-116Z_01a29622-ba94-729a-9b82-e736c6765315.jsonl`): `ai-gateway/gemini/gemini-4-neon` (`xhigh` reasoning) performed all steps (source review, ledger auditing, bug-class pass, variant and duplicate analysis, and report authoring). No refusal fallback occurred and no subagents were spawned.
- Note per standing rule: this lane is a source-review finder lane running on Gemini; no fix patches or public submission prose were written or queued.
