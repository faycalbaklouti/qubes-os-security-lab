# Findings — X44-0075

Chunk: `X44-0075` (`r44`, class `G`, 1,347 lines, 12 functions):
- `xen/arch/x86/x86_emulate/fpu.c:1-489`
- `xen/arch/x86/x86_emulate/private.h:1-858`

---

## LEAD X44-0075-01 | xen/arch/x86/x86_emulate/private.h:768 | `get_fpu()` sets `fpu_type` before `ops->get_fpu` validation, causing a hypervisor NULL function pointer call in `put_fpu()` from PV64 `ptwr_do_page_fault()`

- **Path from attacker to the line:**
  1. Untrusted PV64 domain (e.g., a compromised Qubes PV64 Linux stub domain running a qube's device model, or any PV64 guest) enables writable pagetables via hypercall `HYPERVISOR_vm_assist(VMASST_CMD_enable, VMASST_TYPE_writable_pagetables)` -> `do_vm_assist()` (`xen/common/domain.c:2378-2390`). `VMASST_TYPE_writable_pagetables` is permitted in `PV64_VM_ASSIST_MASK` (`xen/arch/x86/include/asm/domain.h:782,790`).
  2. PV64 guest kernel executes a memory-writing x87 FPU instruction (any of `0xd9 /2,/3,/6,/7`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3,/6,/7`, `0xdf /1,/2,/3,/6,/7`, e.g., `fst m32fp` = `d9 10`) targeting a mapped read-only L1 pagetable page.
  3. Hardware raises a write `#PF` (`PFEC_page_present | PFEC_write_access`, `guest_kernel_mode(v, regs)` true) -> `do_page_fault()` -> `fixup_page_fault()` (`xen/arch/x86/traps.c:1707-1722`) -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:415-444`) -> `ptwr_do_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:268-288`).
  4. `ptwr_do_page_fault()` invokes `x86_emulate(ctxt, &ptwr_emulate_ops)` (`xen/arch/x86/pv/ro-page-fault.c:287`), where `ptwr_emulate_ops` (`xen/arch/x86/pv/ro-page-fault.c:259-265`) sets `.validate = pv_emul_is_mem_write`, `.get_fpu = NULL`, `.put_fpu = NULL`, and `.read_segment = NULL`.
  5. `x86emul_decode()` decodes e.g. `0xd9 0x10` (`ctxt->opcode = 0xd9`, `s->modrm = 0x10`, `s->ea.type = OP_MEM`, `s->fpu_ctrl = false`).
  6. `ops->validate` -> `pv_emul_is_mem_write()` (`xen/arch/x86/pv/ro-page-fault.c:18-23`) -> `x86_insn_is_mem_write()` (`xen/arch/x86/x86_emulate/util.c:194-238`) returns `true` for those x87 opcodes, so emulation continues.
  7. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2072-2076`) calls `x86emul_fpu(state, &_regs, &dst, &src, ctxt, ops, &insn_bytes, &fpu_type, mmvalp)`.
  8. `x86emul_fpu()` (`xen/arch/x86/x86_emulate/fpu.c:130-132`, and identically at lines 106, 233, 254, 312, 338, 403, 425) passes `host_and_vcpu_must_have(fpu)` and invokes `get_fpu(X86EMUL_FPU_fpu)`.
  9. `get_fpu()` (`xen/arch/x86/x86_emulate/private.h:766-770`) assigns `fpu_type = X86EMUL_FPU_fpu` **before** calling `x86emul_get_fpu()`.
  10. `x86emul_get_fpu()` (`xen/arch/x86/x86_emulate/x86_emulate.c:353`) hits `fail_if(!ops->get_fpu)` and returns `X86EMUL_UNHANDLEABLE`, leaving `*fpu_type == X86EMUL_FPU_fpu` and `s->fpu_ctrl == false`.
  11. `x86emul_fpu()` returns `X86EMUL_UNHANDLEABLE`; `x86_emulate()` jumps via `dispatch_from_helper` (`x86_emulate.c:2076,8125`) to `done:` (`x86_emulate.c:8371-8372`), calling `put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, state, ctxt, ops)`.
  12. `put_fpu()` (`xen/arch/x86/x86_emulate/x86_emulate.c:437-494`) enters `else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )`, populates `aux` (falling through `is_pv_vcpu(current)` at line 467 to read segment selectors), and executes `ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux)` at line 493 with `ops->put_fpu == NULL`.

- **What the attacker controls and what goes wrong:**
  The attacker controls the guest instruction bytes causing a write fault on a read-only L1 pagetable (and in PV64 can enable `VMASST_TYPE_writable_pagetables`). Because `get_fpu()` unconditionally mutates `fpu_type` before `x86emul_get_fpu()` validates `ops->get_fpu` and `ops->put_fpu`, and `put_fpu()` assumes `ops->put_fpu != NULL` whenever `type == X86EMUL_FPU_fpu`, the cleanup path calls a `NULL` function pointer in Xen Ring 0:

  ```c
  /* xen/arch/x86/x86_emulate/private.h:766-770 */
  #define get_fpu(type)                                           \
  do {                                                            \
      rc = x86emul_get_fpu(fpu_type = (type), ctxt, ops);         \
      if ( rc ) goto done;                                        \
  } while (0)
  ```

  ```c
  /* xen/arch/x86/x86_emulate/x86_emulate.c:353,390 */
  fail_if(!ops->get_fpu);
  ...
  fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu);
  ```

  ```c
  /* xen/arch/x86/x86_emulate/x86_emulate.c:435-496 */
  if ( unlikely(failed_late) && type == X86EMUL_FPU_fpu )
      ops->put_fpu(ctxt, X86EMUL_FPU_fpu, NULL);
  else if ( unlikely(type == X86EMUL_FPU_fpu) && !state->fpu_ctrl )
  {
      ...
      ops->put_fpu(ctxt, X86EMUL_FPU_none, &aux);
  }
  else if ( type != X86EMUL_FPU_none && ops->put_fpu )
      ops->put_fpu(ctxt, X86EMUL_FPU_none, NULL);
  ```

  Consequences:
  1. **`shown`**: Immediate Ring 0 NULL function pointer call (`#PF` at RIP `0x0`, or `#CP` if IBT is checked before fetch) in Xen -> host panic / full host DoS from any PV64 domain with kernel code execution. (Also applies to `mmio_ro_emulate_ops` / `mmcfg_intercept_ops` in dom0, and to `hvm_shadow_emulator_ops` if `CONFIG_SHADOW_PAGING=y`.)
  2. **`shown`**: Secondary consequence for HVM/PVH domains (where `ops->put_fpu == hvmemul_put_fpu` is non-NULL): when `x86emul_get_fpu(X86EMUL_FPU_fpu)` raises `#NM` because guest `CR0.EM == 1` or `CR0.TS == 1` (`x86_emulate.c:415,419-421`), `fpu_type` is already `X86EMUL_FPU_fpu` and `state->fpu_ctrl` is `false` (even for control instructions such as `fnstcw`/`fldcw`/`fnstenv`/`fnstsw`/`fxsave`/`fxrstor`, whose `s->fpu_ctrl = true` runs only after `get_fpu()`). On the `done:` path, `put_fpu()` enters the `!state->fpu_ctrl` branch and overwrites the guest's `FIP`/`FDP`/`FOP` registers in `xsave_area->fpu_sse` (`hvm/emulate.c:2575-2610`) even though the instruction faulted with `#NM` and never executed.

- **Preconditions under Qubes defaults:**
  - Domain type: PV64 domain with guest-kernel code execution. Under Qubes OS defaults, every HVM qube (`sys-net`, `sys-usb`, and any other HVM qube) runs a PV64 Linux stub domain (`qubes-vmm-xen-stubdom-linux`, `CONFIG_XEN_PV=y` in `linux/config/10-xen`). Note that in the default stubdom, QEMU runs in userspace under `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` (`rootfs/init:189`), so reaching guest kernel mode (`guest_kernel_mode(v, regs)`) from a compromised QEMU requires either a stubdom Linux kernel privilege escalation or an existing PV64 guest with kernel control (e.g., if a user runs a PV qube, though AppVMs default to PVH).
  - Xen config: `CONFIG_PV=y`, `CONFIG_HVM=y` (so `X86EMUL_NO_FPU` is not defined), `CONFIG_XSM` is not set (dummy XSM allows `do_vm_assist()`). All match Qubes r44 `xen/.config` (and r43).
  - Could not establish whether the default Qubes PV64 stubdom Linux kernel enables `VMASST_TYPE_writable_pagetables` on boot without inspecting the built stubdom kernel image (`linux` repo not present on `aws`), but any PV64 guest kernel can enable it at runtime via `HYPERVISOR_vm_assist()`.

- **Decisive observation for a lab test:**
  In a PV64 guest kernel with `VMASST_TYPE_writable_pagetables` enabled via `HYPERVISOR_vm_assist()`, executing a memory-writing x87 FPU instruction (such as `fst` / `d9 10`) whose memory operand points to a read-only L1 pagetable page causes Xen to fault with a supervisor page fault at RIP `0x0` inside `x86_emulate()` -> `put_fpu()` (`xen/arch/x86/x86_emulate/x86_emulate.c:493`) and panic the host. After fixing `get_fpu()` (only setting `fpu_type` after `x86emul_get_fpu()` returns `X86EMUL_OKAY`, or guarding `ops->put_fpu` in `put_fpu()`), `x86_emulate()` returns `X86EMUL_UNHANDLEABLE`, `pv_ro_page_fault()` returns `0`, and Xen safely forwards `#PF` to the PV64 guest without crashing.

- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `get_fpu` at `xen/arch/x86/x86_emulate/private.h:747-751` still assigns `fpu_type = (type)` before `x86emul_get_fpu()` checks `ops->get_fpu`, and `put_fpu()` at `x86_emulate.c:478-496` still calls `ops->put_fpu(...)` unconditionally on lines 486 and 543 (introduced by commit `abf5fb62f7` on 2018-03-22, "x86/HVM: eliminate custom #MF/#XM handling", which replaced `fic->type = type` *after* `fail_if(type == X86EMUL_FPU_fpu && !ops->put_fpu)` with eager `fpu_type = (type)` inside the `get_fpu()` macro!).
  - `xsa-history.tsv`: no XSA covers this defect (`fpu.c` has only XSA-469; `private.h` has only XSA-470; `x86_emulate.c` XSA-542 was missing `get_fpu()` in `vcvtps2ph`, a different bug).
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U4/covered-clean.md:28` audited `ops->` hooks but missed `ops->put_fpu` being called through `get_fpu()`'s eager assignment of `fpu_type`; `fourth-pass/w2-2` reported `vcvtps2ph` missing `get_fpu()`. No existing finding or submission covers this NULL `ops->put_fpu` call.

- **r43 comparison:**
  `r43` has the **exact same vulnerable code**: `private.h:751-755` (`get_fpu`), `x86_emulate.c:426-495` (`put_fpu`), and `pv/ro-page-fault.c:258-264` (`ptwr_emulate_ops`).

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu -k 10`, `similar r44:xen/arch/x86/x86_emulate/0fae.c:x86emul_0fae -k 10`, and `query --tree r44 "emulate get_fpu put_fpu cleanup called when get_fpu failed or ops callback is null" -k 10`.
  - Checked all hits (`x86emul_get_fpu`, `put_fpu`, `x86emul_0fae`, `x86_emulate`, `hvmemul_get_fpu`, `hvmemul_put_fpu`):
    - `x86emul_0fae` (`0fae.c:70`): calls `get_fpu(X86EMUL_FPU_fpu)` for `fxsave`/`fxrstor`, but `0fae.c:42` has `fail_if(!ops->blk)` before line 70, and only `hvm_emulate_ops` sets `.blk` (which also sets `.put_fpu`). However, in HVM/PVH if `CR0.TS=1` or `CR0.EM=1` during `fxsave`/`fxrstor`, `get_fpu()` fails with `#NM` before `0fae.c:71` sets `s->fpu_ctrl = true`, triggering the same FIP/FDP/FOP overwrite consequence.
    - `x86_emulate.c:1391` (`evex.opmsk` prefetch): calls `x86emul_get_fpu(fpu_type = X86EMUL_FPU_opmask, ctxt, ops)` eagerly too, then calls `put_fpu(X86EMUL_FPU_opmask, ...)` at line 1417. Because `type == X86EMUL_FPU_opmask != X86EMUL_FPU_fpu`, `put_fpu()` takes the `else if (type != X86EMUL_FPU_none && ops->put_fpu)` branch (line 495), which **does** check `ops->put_fpu != NULL`, so it does not NULL-deref.
    - All other `get_fpu()` calls in `x86_emulate.c` pass `mmx`/`xmm`/`ymm`/`zmm`/`opmask` (`!= X86EMUL_FPU_fpu`), which take the guarded `else if` at `x86_emulate.c:495`. Only `X86EMUL_FPU_fpu` (`fpu.c:106,132,233,254,312,338,403,425` and `0fae.c:70`) enters the unguarded `ops->put_fpu` branches at `x86_emulate.c:436` and `493`.

- **Optional features / Qubes defaults:**
  - `CONFIG_PV=y` and `CONFIG_HVM=y`: enabled in Qubes `xen/.config` (so both `pv_ro_page_fault()` and `x86emul_fpu()` are built).
  - PV64 stub domains: Qubes default for HVM qubes (`qubes-vmm-xen-stubdom-linux`, `linux/config/10-xen` sets `CONFIG_XEN_PV=y`; `qubes-core-admin/templates/libvirt/xen.xml`).
  - `VMASST_TYPE_writable_pagetables`: guest-controllable via `HYPERVISOR_vm_assist()` (`PV64_VM_ASSIST_MASK`, `xen/arch/x86/include/asm/domain.h:782,790`); default at domain creation is off (`d->vm_assist == 0`) unless enabled by guest kernel.
  - `CONFIG_SHADOW_PAGING`: off in Qubes `xen/.config` (HVM shadow path not built on Qubes, though reachable on upstream Xen builds with shadow paging enabled).

- **Ratings:**
  - `defect: high` — Clear regression from commit `abf5fb62f7` that unconditionally calls `ops->put_fpu == NULL` in Ring 0 whenever `get_fpu(X86EMUL_FPU_fpu)` fails on any `x86_emulate_ops` table lacking `get_fpu`/`put_fpu`.
  - `trigger under Qubes defaults: medium` — Deterministically panics the host from any PV64 guest kernel; under Qubes defaults, untrusted PV64 domains are the Linux stub domains (`sys-net-dm`, `sys-usb-dm`, etc.), where a compromised QEMU must first gain stubdom kernel execution (or an attacker already controls a PV64 kernel) to trigger a Ring 1/kernel-mode write fault to an L1 pagetable.

---

## LEAD X44-0075-02 | xen/arch/x86/x86_emulate/fpu.c:434 | `fnstsw %ax` (`0xdf 0xe0`) emits `fbld (%rax)` (`df 20`), reading 10 bytes across 8-byte `dst->val` and corrupting guest x87 stack

- **Path from attacker to the line:**
  1. HVM or PVH guest triggers instruction emulation of `0xdf 0xe0` (`fnstsw %ax`) without a validator rejecting register-only instructions. Possible entry points:
     - `vmx_realmode()` (`xen/arch/x86/hvm/vmx/realmode.c:105,152-190`) on Intel hosts lacking `unrestricted_guest` (or booted with `unrestricted_guest=0`);
     - `hvm_ud_intercept()` (`xen/arch/x86/hvm/hvm.c:3833-3875`) when `hvm_fep` is enabled (`opt_hvm_fep`);
     - `hvm_emulate_one_vm_event()` (`xen/arch/x86/hvm/emulate.c:2864-2897`) when `vm_event` introspection requests emulation;
     - `handle_mmio()` (`hvm_emulate_one_insn(x86_insn_is_mem_access, "MMIO")`) **cannot** reach `0xdf 0xe0` directly because `x86_insn_is_mem_access()` (`util.c:31-107`) returns `false` for `0xdf` with `modrm_mod == 3` (`ea.type == OP_REG`).
  2. `x86emul_decode()` (`decode.c:1286`) decodes `0xdf 0xe0`: `s->modrm = 0xe0`, `s->modrm_mod = 3`, `s->modrm_reg = (0xe0 & 0x38) >> 3 = 4`, `s->modrm_rm = 0`.
  3. `x86_emulate()` (`x86_emulate.c:2072-2076`) -> `x86emul_fpu()` (`fpu.c:423-435`).

- **What the attacker controls and what goes wrong:**
  In `case 0xdf:` -> `case 0xe0:` (`/* fnstsw %ax */`), `fpu.c:434` invokes `emulate_fpu_insn_memdst(b, s->modrm_reg & 7, dst->val)`:

  ```c
  /* xen/arch/x86/x86_emulate/fpu.c:33-42 */
  #define emulate_fpu_insn_memdst(opc, ext, arg)                          \
  do {                                                                    \
      void *_p = get_stub(stub);                                          \
      /* ModRM: mod=0, reg=ext, rm=0, i.e. a (%rax) operand */            \
      *insn_bytes = 2;                                                    \
      memcpy(_p, ((uint8_t[]){ opc, ((ext) & 7) << 3 }), 2); _p += 2;     \
      place_ret(_p);                                                      \
      invoke_stub("", "", "+m" (arg) : "a" (&(arg)));                     \
      put_stub(stub);                                                     \
  } while (0)
  ```

  ```c
  /* xen/arch/x86/x86_emulate/fpu.c:428-435 */
        case 0xe0:
            /* fnstsw %ax */
            s->fpu_ctrl = true;
            dst->bytes = 2;
            dst->type = OP_REG;
            dst->reg = (void *)&regs->ax;
            emulate_fpu_insn_memdst(b, s->modrm_reg & 7, dst->val);
            break;
  ```

  Because `b == 0xdf` and `s->modrm_reg & 7 == 4`, the macro writes bytes `0xdf, (4 << 3) = 0x20` into the emulation stub. Disassembling `df 20 c3` confirms this is **`fbld (%rax)`** (80-bit packed BCD load from memory onto the x87 stack), **not** `fnstsw (%rax)` (which is `dd 38`, i.e., opcode `0xdd`, reg `7`).

  Consequences:
  1. **`shown`**: `fbld (%rax)` reads **10 bytes** from `&dst->val` (an 8-byte `unsigned long` inside `struct operand dst` on `x86_emulate()`'s stack at `x86_emulate.c:1272`), performing a 2-byte out-of-bounds field read into the adjacent `dst.orig_val` (`private.h:104-107`). In `x86_emulate()`, `dst` is zero-initialized (`struct operand dst = { .reg = PTR_POISON };`), so bytes 0..9 are all zero (no host stack secret leak unless `dst.orig_val` was set, which does not happen for `DstImplicit` `0xdf`).
  2. **`shown`**: Instead of storing the 16-bit FPU Status Word into `dst->val` (and thus guest `%ax`), `fbld (%rax)` pushes `0.0` onto the guest's x87 register stack (corrupting `ST(0)`..`ST(7)` or raising `#IS` stack overflow), leaves `dst->val == 0` (clobbering guest `%ax` with `0`), and—because `fbld` is a waiting instruction unlike non-waiting `fnstsw`—raises `#MF` if any unmasked x87 exception is pending.
  3. **`inferred`**: Under `x86_emulate()`'s `emulation_stub_failure:` path, if `fbld` triggers `#MF`, `x86_emulate()` injects `#MF` to the guest on a non-waiting `fnstsw %ax` instruction and leaves `x86emul_fpu()`'s stub unmapped/leaked (see X44-0075-03).

- **Preconditions under Qubes defaults:**
  - Requires reaching `x86emul_fpu()` for `0xdf 0xe0` (`modrm_mod == 3`, `ea.type == OP_REG`).
  - Under Qubes OS defaults on modern Intel/AMD CPUs:
    - Intel `unrestricted_guest` is enabled by default (`opt_unrestricted_guest_enabled = true` in `xen/arch/x86/hvm/vmx/vmcs.c:40`) and supported on all Westmere+ CPUs, so `vmx_realmode()` is not entered unless hardware lacks unrestricted guest or `unrestricted_guest=0` is passed.
    - `CONFIG_HVM_FEP` is disabled (`# CONFIG_HVM_FEP is not set` in Qubes `xen/.config`).
    - `vm_event` introspection is not enabled by default in Qubes.
    - MMIO emulation (`hvm_emulate_one_mmio`) rejects `0xdf 0xe0` in `hvmemul_validate()` via `x86_insn_is_mem_access() == false`.
    - Could not find any other default Qubes HVM/PVH path that calls `hvm_emulate_one()` with `validate == NULL` on modern CPUs.

- **Decisive observation for a lab test:**
  On an HVM guest with `fnstsw %ax` (`df e0`) emulated (e.g., via `vmx_realmode` with `unrestricted_guest=0`, or in the `tools/tests/x86_emulator` harness), pre-loading `ST(0)` and a non-zero FSW (e.g., via `fld1` + `fcom`) and emulating `0xdf 0xe0` overwrites `%ax` with `0` instead of the FSW and pushes an extra `0.0` onto `ST(0)`. Fixing line 434 to `emulate_fpu_insn_memdst(0xdd, 7, dst->val)` (matching `case 0xdd` `/7` `fnstsw m2byte`) returns the real FSW in `%ax` without touching the x87 stack.

- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed**. `xen/arch/x86/x86_emulate/fpu.c:434` still has `emulate_fpu_insn_memdst(b, s->modrm_reg & 7, dst->val);` (introduced by commit `3f9b01d651` on 2018-03-01, "x86emul: make all FPU emulation use the stub", which replaced `emulate_fpu_insn_memdst("fnstsw", dst.val)` with `emulate_fpu_insn_memdst(b, modrm_reg & 7, dst.val)` overlooking that `fnstsw %ax` has opcode `0xdf`/reg `4` whereas `fnstsw m16` has opcode `0xdd`/reg `7`).
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): no hit for `fnstsw` bug. `tools/tests/x86_emulator/predicates.c:1035` only tests `0xdf 0xe0` decode predicates, not execution.

- **r43 comparison:**
  `r43` has the **exact same code** at `xen/arch/x86/x86_emulate/fpu.c:432`.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu -k 10` and `query --tree r44 "emulate x87 FPU instruction via stub with ModRM memory operand fnstsw" -k 10`.
  - Audited every other call to `emulate_fpu_insn_memdst` and `emulate_fpu_insn_memsrc` in `fpu.c`:
    - `0xd8` default (`fpu.c:125`): `ea.type == OP_MEM`, `b == 0xd8`, reg 0..7 -> valid `fadd/fmul/fcom/fcomp/fsub/fsubr/fdiv/fdivr m32fp`.
    - `0xd9` `/0,/2,/3,/5,/7` (`fpu.c:175,181,209,216`): `ea.type == OP_MEM`, `b == 0xd9`, reg matches memory form (`fld`/`fst`/`fstp`/`fldcw`/`fnstcw`).
    - `0xda` default (`fpu.c:248`): `ea.type == OP_MEM`, `b == 0xda`, reg 0..7 -> valid `fi* m32int`.
    - `0xdb` `/0,/1,/2,/3,/5,/7` (`fpu.c:280,286,292,297`): `ea.type == OP_MEM`, `b == 0xdb`, reg matches memory form (`fild`/`fisttp`/`fist`/`fistp`/`fld m80`/`fstp m80`).
    - `0xdc` default (`fpu.c:331`): `ea.type == OP_MEM`, `b == 0xdc`, reg 0..7 -> valid `f* m64fp`.
    - `0xdd` `/0,/1,/2,/3,/7` (`fpu.c:354,363,387`): `ea.type == OP_MEM`, `b == 0xdd`, reg matches memory form (`fld`/`fisttp`/`fst`/`fstp`/`fnstsw m16`).
    - `0xde` default (`fpu.c:418`): `ea.type == OP_MEM`, `b == 0xde`, reg 0..7 -> valid `fi* m16int`.
    - `0xdf` `/0../7` (`fpu.c:451-467`): `ea.type == OP_MEM`, `b == 0xdf`, reg matches memory form.
    - Only `0xdf 0xe0` (`fpu.c:434`) passes a `mod == 3` register-form opcode/reg pair into `emulate_fpu_insn_memdst`, where clearing `mod` to `0` turns `fnstsw %ax` into `fbld (%rax)`.

- **Optional features / Qubes defaults:**
  - `unrestricted_guest`: default `true` in Xen (`xen/arch/x86/hvm/vmx/vmcs.c:40`); hardware-dependent (always available on Qubes-supported modern Intel CPUs); not changeable by guest.
  - `CONFIG_HVM_FEP`: disabled in Qubes `xen/.config`; not changeable by guest.
  - `vm_event`: disabled by default in Qubes; not changeable by guest.

- **Ratings:**
  - `defect: high` — Unambiguously wrong opcode emitted into the execution stub (`fbld (%rax)` instead of `fnstsw (%rax)`), performing a 10-byte read across an 8-byte `unsigned long` field and corrupting guest x87 state.
  - `trigger under Qubes defaults: low` — Not reachable through standard MMIO emulation on Qubes defaults because `x86_insn_is_mem_access()` rejects `0xdf 0xe0`; requires `vmx_realmode` (`unrestricted_guest=0` / legacy Intel CPU), `hvm_fep`, or `vm_event`.

---

## LEAD X44-0075-03 | xen/arch/x86/x86_emulate/fpu.c:486 | `emulation_stub_failure:` in `x86emul_fpu()` skips `put_stub(stub)` and returns to `x86_emulate.c:8391` with `stub.func == NULL`

- **Path from attacker to the line:**
  1. HVM or PVH guest triggers emulation of an x87 FPU instruction via MMIO (`handle_mmio()` -> `hvm_emulate_one()` -> `x86_emulate()` -> `x86emul_fpu()` at `x86_emulate.c:2074`) or `vmx_realmode` / `vm_event` / FEP.
  2. Inside `x86emul_fpu()`, one of the four stub macros (`emulate_fpu_insn_memdst`, `emulate_fpu_insn_memsrc`, `emulate_fpu_insn_stub`, `emulate_fpu_insn_stub_eflags`, `fpu.c:33-76`) allocates `x86emul_fpu()`'s local `struct x86_emulate_stub stub` via `get_stub(stub)` and executes `invoke_stub(...)`.
  3. The instruction in the stub raises a CPU exception caught by `_ASM_EXTABLE(.Lret%=, .Lfix%=)` (`private.h:722-738`) — e.g., `#MF` from a pending unmasked x87 exception on any waiting FPU instruction (trivially triggerable by any HVM/PVH guest via MMIO), or `#UD` if a stub opcode faults on the host CPU.
  4. `invoke_stub()` jumps to `emulation_stub_failure:` (`fpu.c:486-487`), which returns `X86EMUL_stub_failure` directly without calling `put_stub(stub)`.
  5. `x86_emulate()` receives `X86EMUL_stub_failure` at `x86_emulate.c:8114-8115` and jumps to `x86_emulate.c:8378` (`emulation_stub_failure:`), where `x86_emulate()`'s own local `stub` (`x86_emulate.c:1275`) is still zero-initialized (`stub.func == NULL`, `stub.ptr == NULL`).

- **What the attacker controls and what goes wrong:**

  ```c
  /* xen/arch/x86/x86_emulate/fpu.c:481-489 */
   done:
      put_stub(stub);
      return rc;

  #ifdef __XEN__
   emulation_stub_failure:
      return X86EMUL_stub_failure;
  #endif
  }
  ```

  ```c
  /* xen/arch/x86/x86_emulate/x86_emulate.c:8378-8396 */
   emulation_stub_failure:
      if ( stub_exn.info.fields.trapnr == X86_EXC_MF )
          generate_exception(X86_EXC_MF);
      if ( stub_exn.info.fields.trapnr == X86_EXC_XM )
      {
          if ( !ops->read_cr || ops->read_cr(4, &cr4, ctxt) != X86EMUL_OKAY )
              cr4 = X86_CR4_OSXMMEXCPT;
          generate_exception(cr4 & X86_CR4_OSXMMEXCPT ? X86_EXC_XM : X86_EXC_UD);
      }
      gprintk(XENLOG_WARNING,
              "exception %u (ec=%04x) in emulation stub (line %u)\n",
              stub_exn.info.fields.trapnr, stub_exn.info.fields.ec,
              stub_exn.line);
      gprintk(XENLOG_INFO, "  stub: %"__stringify(MAX_INST_LEN)"ph\n",
              stub.func);
      if ( stub_exn.info.fields.trapnr == X86_EXC_UD )
          generate_exception(X86_EXC_UD);
      domain_crash(current->domain);
  ```

  Consequences:
  1. **`shown`**: `put_stub(stub)` is skipped on every stub exception in `x86emul_fpu()` (including normal guest-triggerable `#MF` exceptions during MMIO FPU emulation). Under Qubes release builds (`NDEBUG`, directmap), `unmap_domain_page()` is a no-op for directmap MFNs (`xen/arch/x86/domain_page.c:72-73,176-177`) and HVM/PVH domains do not use PV mapcache (`domain_page.c:77-78`), so no leak occurs on Qubes release builds; in debug builds with PV mapcache, it leaks a mapcache reference.
  2. **`shown`**: If any exception other than `#MF` or `#XM` occurs inside `x86emul_fpu()`'s stub (for example, `#UD` on an unsupported/undocumented x87 opcode in `fpu.c` such as `0xd9 0xd8..0xdf` or `0xdf 0xd0..0xdf` on a CPU that rejects it, or `#UD` on `0xda/0xdb/0xdf` `fcmov`/`fcomi` if a host lacked CMOV while `vcpu_has_cmov` was set), `x86_emulate.c:8391-8392` calls `gprintk(XENLOG_INFO, "  stub: %15ph\n", stub.func)` with `stub.func == NULL` (since `x86emul_fpu()` used its own local `stub` rather than `x86_emulate()`'s). `vsprintf.c:337-377` (`case 'h':`) does **not** check `hex_buffer == NULL` before dereferencing `hex_buffer[i]`. When `guest_loglvl` permits `XENLOG_INFO` (e.g., `guest_loglvl=all` or debug builds), this causes an immediate hypervisor NULL pointer dereference panic. Under Qubes release defaults (`NDEBUG`, default `guest_loglvl=none/warning`), `XENLOG_GUEST_UPPER_THRESHOLD == 2` suppresses `XENLOG_INFO` in `vprintk_common()` before `vsnprintf()` runs (`xen/drivers/char/console.c:154,907-909`), masking the NULL dereference.

- **Preconditions under Qubes defaults:**
  - Skipping `put_stub(stub)` on `#MF`: trivially triggerable by any HVM or PVH guest performing an MMIO x87 FPU instruction with a pending unmasked FPU exception, but harmless on Qubes release (`NDEBUG`) builds because HVM/PVH stubs use directmap.
  - NULL dereference in `gprintk(..., "%15ph", stub.func)`: requires (a) a non-`#MF`/`#XM` exception inside `x86emul_fpu()`'s stub, AND (b) `guest_loglvl` configured to print `INFO` (not the Qubes default in `qubes-anaconda/qubesos.conf:56`, though enabled in openQA/CI `guest_loglvl=all` and debug builds). Could not establish whether any undocumented x87 opcodes in `fpu.c` (`0xd9 0xd8..0xdf`, `0xdd 0xc8..0xcf`, `0xde 0xd0..0xd7`, `0xdf 0xc8..0xdf`, `0xdb 0xe0/0xe1/0xe4`) raise `#UD` on modern Intel/AMD CPUs reachable through MMIO (`modrm_mod == 3` is filtered out by `x86_insn_is_mem_access()`).

- **Decisive observation for a lab test:**
  On a Xen build booted with `guest_loglvl=all` (or `CONFIG_DEBUG=y`), if a stub inside `x86emul_fpu()` (or `x86_emul_rmw()` for `cmpccxadd`) raises `#UD` or any non-`#MF`/`#XM` exception, `x86_emulate.c:8391` triggers a supervisor `#PF` reading address `0x0` in `vsprintf.c:377`. On `CONFIG_DEBUG=y`, triggering `#MF` in an emulated MMIO FPU instruction leaks a stub `unmap_domain_page()` call.

- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed** in `fpu.c:486-487` and `x86_emulate.c:8455-8456, 8679-8680`.
  - `xsa-history.tsv`: XSA-470 fixed `invoke_stub()` extable registration in `private.h` (`b9f83119750f`), not `emulation_stub_failure:` in `fpu.c` or `x86_emulate.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json:196` noted the missing `put_stub(stub)` at `fpu.c:481` as a debug-only mapcache leak (non-QSB); it did **not** note the `stub.func == NULL` dereference at `x86_emulate.c:8391-8392` via `X86EMUL_stub_failure` from `x86emul_fpu()` / `x86_emul_rmw()`.

- **r43 comparison:**
  `r43` has the **exact same code** in `fpu.c:481-484` and `x86_emulate.c:8387-8396`.

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu -k 10` and `query --tree r44 "emulation stub invoke_stub put_stub exception failure path" -k 10`, plus grepped all `emulation_stub_failure` occurrences across `xen/arch/x86/x86_emulate/`:
    - **Variant found in `x86_emul_rmw()` (`xen/arch/x86/x86_emulate/x86_emulate.c:8490-8617`)**: `case rmw_cmpccxadd:` allocates a local `struct x86_emulate_stub stub = {}` at line 8490, calls `invoke_stub()` at line 8506, and on exception jumps to `emulation_stub_failure:` at line 8615, which returns `X86EMUL_stub_failure` without calling `put_stub(stub)`, and returns to `x86_emulate.c:8136-8137` -> `8378` where `x86_emulate()`'s `stub.func` is `NULL` (exact same pair of bugs).
    - `x86_emulate.c` itself calls `put_stub(stub)` at `done:` (`line 8373`), which is reached after `emulation_stub_failure:`.

- **Optional features / Qubes defaults:**
  - `guest_loglvl`: default `none/warning` on Qubes release builds (`qubes-anaconda/qubesos.conf:56` does not set `guest_loglvl`; Xen default in `console.c:154-155` is `XENLOG_GUEST_UPPER_THRESHOLD = 2`, dropping `XENLOG_INFO`); not changeable by guest.
  - `CONFIG_DEBUG`: disabled in Qubes `xen/.config`.

- **Ratings:**
  - `defect: medium` — `emulation_stub_failure:` in `x86emul_fpu()` omits `put_stub(stub)` and hands `X86EMUL_stub_failure` to `x86_emulate.c:8391` where `stub.func` is `NULL`, causing a NULL dereference under `%15ph` when `XENLOG_G_INFO` is logged.
  - `trigger under Qubes defaults: low` — On Qubes release defaults (`NDEBUG`, default `guest_loglvl=none/warning`), `unmap_domain_page()` is a no-op on directmap for HVM/PVH and `XENLOG_G_INFO` is suppressed before formatting; requires non-default `guest_loglvl=all` (or debug build) plus a non-`#MF`/`#XM` stub exception.

---

## LEAD X44-0075-04 | xen/arch/x86/x86_emulate/fpu.c:295 | `fpu_memdst80` (`fstp m80fp` / `fbstp m80dec`) omits `dst->type = OP_MEM`, breaking FPU backout on MMIO retry or write fault

- **Path from attacker to the line:**
  1. HVM or PVH guest executes `0xdb /7` (`fstp m80fp`) or `0xdf /6` (`fbstp m80dec`) targeting an MMIO address (requiring a QEMU/IOREQ write round-trip returning `X86EMUL_RETRY`) or an unmapped/read-only/split-page address where `ops->write()` fails with `X86EMUL_EXCEPTION` (`#PF`) or `X86EMUL_RETRY`.
  2. `handle_mmio()` -> `hvm_emulate_one()` -> `x86_emulate()` -> `x86emul_fpu()` (`fpu.c:294-302` or `fpu.c:464-465` -> `goto fpu_memdst80`).

- **What the attacker controls and what goes wrong:**
  Compare `fpu_memdst16`/`32`/`64` (`fpu.c:178-182, 213-217, 360-364`) against `fpu_memdst80` (`fpu.c:295-302`):

  ```c
  /* xen/arch/x86/x86_emulate/fpu.c:294-302 */
            case 7: /* fstp m80fp */
            fpu_memdst80:
                fail_if(!ops->write);
                emulate_fpu_insn_memdst(b, s->modrm_reg & 7, *mmvalp);
                if ( fpu_check_write() &&
                     (rc = ops->write(s->ea.mem.seg, s->ea.mem.off, mmvalp,
                                      10, ctxt)) != X86EMUL_OKAY )
                    goto done;
                break;
  ```

  ```c
  /* xen/arch/x86/x86_emulate/x86_emulate.c:8371-8373 */
   done:
      put_fpu(fpu_type, insn_bytes > 0 && dst.type == OP_MEM, state, ctxt, ops);
      put_stub(stub);
  ```

  `emulate_fpu_insn_memdst()` executes `fstpt (%rax)` / `fbstp (%rax)` on the host FPU, which **pops the x87 register stack** (`TOP` incremented, `ST(0)` tag marked empty) and sets `*insn_bytes = 2`. Unlike `fpu_memdst16`/`32`/`64`, `fpu_memdst80` never sets `dst->type = OP_MEM` (it leaves `dst->type == OP_NONE`) and calls `ops->write()` inline. When `ops->write()` returns non-zero (`X86EMUL_RETRY` for MMIO IOREQ submission, or `X86EMUL_EXCEPTION` for `#PF`), `x86_emulate()` reaches `done:` (`x86_emulate.c:8372`) and evaluates `failed_late = (insn_bytes > 0 && dst.type == OP_MEM)`, which is **`false`**!

  Consequences (guest-visible emulation correctness bug, no host impact):
  1. **`shown`**: `put_fpu()` does **not** pass `backout = X86EMUL_FPU_fpu` to `hvmemul_put_fpu()`, so `vcpu_restore_fpu()` is not called to roll back the popped x87 stack from the snapshot latched in `hvmemul_get_fpu()` (`hvm/emulate.c:2530`). Instead, `put_fpu()` enters the normal `!state->fpu_ctrl` path (`x86_emulate.c:437`), latching the *post-pop* FPU state and overwriting `FIP`/`FDP`/`FOP`.
  2. **`shown`**: On a `#PF`, guest x87 state is corrupted instead of remaining architecturally unchanged. On an MMIO `X86EMUL_RETRY`, when Xen re-executes `fstp m80fp` / `fbstp m80dec` after the IOREQ completes, `ST(0)` has already been popped on pass 1, so pass 2 pops `ST(1)` (or faults with stack underflow `#IS`).
  3. **`shown`**: Similarly, in `fpu.c:188-201` (`fldenv`/`fnstenv`) and `fpu.c:370-383` (`frstor`/`fnsave`), `s->fpu_ctrl = true` is set *after* `ops->blk()` succeeds, so if `ops->blk()` returns an error (`#PF` or `X86EMUL_RETRY`), `put_fpu()` treats the faulted control instruction as a non-control FPU instruction and overwrites `FIP`/`FDP`/`FOP`.

- **Preconditions under Qubes defaults:**
  - Any HVM or PVH guest executing `fstp m80fp` (`db /7`) or `fbstp` (`df /6`) to an MMIO page or a page that triggers `#PF` on `ops->write()`. Affects only the guest's own x87 register state (no host/cross-domain security impact).

- **Decisive observation for a lab test:**
  Inside an HVM guest, pushing a value onto `ST(0)` and executing `fstpt` (`db 38`) targeting a read-only/unmapped address handled by MMIO emulation or a QEMU MMIO BAR causes `ST(0)` to be popped before the `#PF` handler runs (or popped twice across an MMIO `X86EMUL_RETRY` cycle).

- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed** (`xen/arch/x86/x86_emulate/fpu.c:295-302`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no existing report or XSA.

- **r43 comparison:**
  `r43` has the **exact same code** (`xen/arch/x86/x86_emulate/fpu.c:295-302`).

- **Variants:**
  - Ran `xenidx.py query --tree r44 "FPU instruction writeback failure backout restore FPU register state" -k 10` and checked all memory-writing paths in `fpu.c` and `x86_emulate.c`:
    - `fpu_memdst16` (`fpu.c:214`), `fpu_memdst32` (`fpu.c:179`), `fpu_memdst64` (`fpu.c:361`) all assign `*dst = s->ea;` (setting `dst->type = OP_MEM`), so `x86_emulate.c:8372` computes `failed_late == true` properly.
    - `vcvtps2ph` (`x86_emulate.c:7367-7380`) explicitly latches and restores `mxcsr` on `ops->write` failure.
    - Only `fpu_memdst80` (`fpu.c:295-302`) invokes `ops->write()` directly while leaving `dst->type == OP_NONE`.

- **Optional features / Qubes defaults:**
  - Standard HVM/PVH MMIO emulation (`CONFIG_HVM=y`), active by default on all Qubes HVM/PVH qubes; guest-only functional defect (no security boundary crossed).

- **Ratings:**
  - `defect: medium` — Violates x86 architectural fault atomicity and breaks MMIO retry semantics for `fstp m80fp` and `fbstp`, though impact is limited to the executing guest's own x87 state.
  - `trigger under Qubes defaults: high` — Directly reachable by any HVM/PVH qube via standard MMIO emulation (non-security guest-self-only bug).

---

## LEAD X44-0075-05 | xen/arch/x86/x86_emulate/fpu.c:28 | `fpu_check_write()` uses non-`volatile` `asm ( "fnstsw %0" : "=am" (fsw) )` without inputs, permitting compiler hoisting/reordering

- **Path from attacker to the line:**
  1. HVM or PVH guest executes a memory-writing non-control x87 FPU instruction (`0xd9 /2,/3`, `0xdb /1,/2,/3,/7`, `0xdd /1,/2,/3`, `0xdf /1,/2,/3,/6,/7`) via MMIO emulation (`handle_mmio()` -> `hvm_emulate_one()` -> `x86_emulate()` -> `x86emul_fpu()`).
  2. `x86emul_fpu()` calls `fpu_check_write()` at `fpu.c:225`, `298`, or `395` immediately after `emulate_fpu_insn_memdst()`.

- **What the attacker controls and what goes wrong:**

  ```c
  /* xen/arch/x86/x86_emulate/fpu.c:24-31 */
  static inline bool fpu_check_write(void)
  {
      uint16_t fsw;

      asm ( "fnstsw %0" : "=am" (fsw) );

      return !(fsw & FSW_ES);
  }
  ```

  In GNU C extended inline assembly, an `asm` statement with at least one output operand (`"=am" (fsw)`) and no `volatile` qualifier is treated by the compiler as a pure function of its inputs. Because this `asm` has **zero inputs**, zero memory dependencies, and **no `volatile`**, GCC/Clang is legally permitted to hoist `fnstsw` before `get_fpu()` or before `invoke_stub()`, or merge/CSE it across FPU state transitions. (Verified locally with GCC 13.3 `-O2`: in a loop calling an `asm volatile` stub followed by `fpu_check_write()`, GCC hoisted `fnstsw %ax` completely *before* the `asm volatile` call.)

  Consequences:
  1. **`shown` (compiler-dependent)**: If the compiler hoists `fnstsw` ahead of `get_fpu()` or `invoke_stub()` under LTO/PGO/future compiler versions:
     - If hoisted before `invoke_stub()`, `fpu_check_write()` tests the *pre-instruction* `FSW.ES` instead of the *post-instruction* `FSW.ES`, either writing uninitialized/stale `dst->val` / `*mmvalp` (0xaa fill or 0) to guest memory after an FPU exception, or wrongly suppressing a valid memory write.
     - Note: in Xen's standard build, `put_stub(stub)` (`unmap_domain_page`) and `invoke_stub()` (`asm volatile` with memory operand) currently tend to keep `fnstsw` after the call in non-LTO GCC `-O2` (verified in a standalone GCC 13.3 `-O2` model without loops), so miscompilation depends on compiler version and optimization pass (e.g., if `unmap_domain_page` is inlined or LTO/CSE moves `fnstsw`).

- **Preconditions under Qubes defaults:**
  - Depends on the exact code generated by the Qubes Xen build compiler (`gcc 14.3.1-4.fc41` with Xen release flags). Could not inspect the compiled `xen-syms` binary on `aws2` (`meta/r44/build/` only contains `.tsv` metadata, not `xen-syms`). Even if hoisted, the impact is limited to the executing guest's own memory write suppression (or writing `0xaa` pattern from `*mmvalp` to the guest's own memory), not host corruption or host memory disclosure (`dst.val` is zero-initialized and `*mmvalp` is `memset` to `0xaa` at `x86_emulate.c:1320`).

- **Decisive observation for a lab test:**
  Disassemble `x86emul_fpu` in the shipped `xen-syms` binary and check whether every `fnstsw` instruction is ordered strictly after the corresponding `INDIRECT_CALL` (`invoke_stub`) and `get_fpu()`. Adding `volatile` (`asm volatile ( "fnstsw %0" : "=am" (fsw) );`) eliminates the compiler reordering hazard unconditionally.

- **Duplicate search:**
  - Upstream newest tree (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): **unfixed** (`xen/arch/x86/x86_emulate/fpu.c:28`, originally added in commit `48965ec2c6` "x86emul: suppress memory writes after faulting FPU insns").
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no existing report or XSA.

- **r43 comparison:**
  `r43` has the **exact same code** (`xen/arch/x86/x86_emulate/fpu.c:28`).

- **Variants:**
  - Ran `xenidx.py similar r44:xen/arch/x86/x86_emulate/fpu.c:fpu_check_write -k 10` and `query --tree r44 "inline asm fnstsw stmxcsr without volatile reading floating point status word" -k 10`, and inspected nearby files:
    - `xen/arch/x86/hvm/emulate.c:2535` (`hvmemul_get_fpu`): `asm ( "fnstcw %0" : "=m" (fcw) );` — also lacks `volatile` (after `vcpu_save_fpu(curr)`).
    - `xen/arch/x86/x86_emulate/x86_emulate.c:8203`: `asm ( "stmxcsr %0" : "=m" (mxcsr) );` — also lacks `volatile`.
    - `xen/arch/x86/x86_emulate/blk.c:168,170`: `asm ( "fnsave %0" : "+m" (fpstate) );` and `asm ( "fnstenv %0" : "+m" (fpstate.env) );` — lack `volatile` (note `fnsave` also resets FPU state, a side effect!).
    - By contrast, `0fae.c:88,97` (`ldmxcsr`/`stmxcsr`) and `blk.c:156,159,266,268,283,285,304,306` (`frstor`/`fldenv`/`fxsave`/`fxrstor`) properly use `asm volatile`.

- **Optional features / Qubes defaults:**
  - `CONFIG_HVM=y` (default on Qubes); compiler-dependent latent bug, guest-only impact.

- **Ratings:**
  - `defect: low` — Missing `volatile` on zero-input inline assembly reading mutable architectural FPU state (`FSW`), violating GCC inline-asm ordering guarantees (and matched by similar omissions in `hvmemul_get_fpu`, `blk.c`, and `x86_emulate.c`).
  - `trigger under Qubes defaults: unknown` — Whether `gcc 14.3.1-4.fc41` actually hoists `fnstsw` in the Qubes `xen-syms` binary was not checked (binary not present in `/srv/lanes/xenwave/meta/r44/build`); even if hoisted, impact is limited to guest-visible FPU writeback semantics.
