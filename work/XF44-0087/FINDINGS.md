# Findings — X44-0087 (`xen/arch/x86/pv/emul-priv-op.c`, tree `r44`)

## LEAD X44-0087-01 | xen/arch/x86/pv/emul-priv-op.c:1445 | `pv_emulate_sw_interrupt()` leaves `cpu_policy` NULL and `addr_size` zero, crashing Xen (unpatched XSA-551)

- **Path from attacker to line:**
  1. Untrusted PV64 guest (under Qubes defaults, any HVM qube's PV64 stub domain, e.g., `sys-net-dm`, `sys-usb-dm`, or user HVM stubdom) executes `INT $N` (`0xcd N`) where `N` is a non-`0x80` software interrupt vector permitted by the guest's `trap_ctxt[N]` DPL (set via `HYPERVISOR_set_trap_table`).
  2. Hardware raises `#GP` with `regs->error_code = (N << 3) | X86_XEC_IDT` because Xen's IDT gates have DPL 0.
  3. `do_general_protection()` (`xen/arch/x86/traps.c:1407,1441-1450`) checks `regs->error_code & X86_XEC_IDT` and `permit_softint(TI_GET_DPL(ti), v, regs)` and calls `pv_emulate_sw_interrupt(regs)` (`traps.c:1449`).
  4. `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1441-1460`) leaves `ctxt.ctxt.cpu_policy == NULL` and `ctxt.ctxt.addr_size == 0`, reads CS (`1453-1458`), and calls `x86_decode_insn(&ctxt.ctxt, insn_fetch)` (`1460`).
  5. `x86_decode_insn()` (`xen/arch/x86/x86_emulate/decode.c:22-38`) calls `x86emul_decode()` (`decode.c:1003,1021-1022`), which computes `def_op_bytes = def_ad_bytes = ctxt->addr_size / 8 = 0` and fetches instruction bytes via `insn_fetch()` (`emul-priv-op.c:1307-1325`) -> `pv_emul_virt_to_linear()` (`emul-priv-op.c:589-604`).
  6. Because `ctxt->addr_size == 0 < 64`, `pv_emul_virt_to_linear()` truncates `RIP` via `*addr = (uint32_t)*addr` (`603`), fetching arbitrary guest bytes placed at `(uint32_t)RIP` instead of `RIP`.
  7. When those bytes encode a `LOCK`-prefixed `MOV` to/from control register (`0xf0 0x0f 0x20 ...` or `0xf0 0x0f 0x22 ...`), `x86emul_decode()` calls `decode_twobyte()` (`decode.c:1791`), which evaluates `vcpu_has_cr8_legacy()` (`decode.c:783`, `private.h:559`: `ctxt->cpuid->extd.cr8_legacy`), dereferencing `ctxt->cpu_policy == NULL`.

- **Attacker control and what goes wrong:**
  The guest controls `regs->rip`, `trap_ctxt[N]`, and the memory mapped at both `RIP` (above 4 GiB) and `(uint32_t)RIP` (below 4 GiB) — or concurrently overwrites the bytes at `RIP` from a second vCPU.

  Quoted vulnerable code (`xen/arch/x86/pv/emul-priv-op.c:1441-1469`):
  ```c
  void pv_emulate_sw_interrupt(struct cpu_user_regs *regs)
  {
      struct vcpu *curr = current;
      struct domain *currd = curr->domain;
      struct priv_op_ctxt ctxt = {
          .ctxt.regs = regs,
          .ctxt.lma = !is_pv_32bit_domain(currd),
      };
      ...
      if ( !pv_emul_read_descriptor(regs->cs, curr, &ctxt.cs.base,
                                    &ctxt.cs.limit, &ar, 1) ||
           !(ar & _SEGMENT_S) ||
           !(ar & _SEGMENT_P) ||
           !(ar & _SEGMENT_CODE) )
          goto error;

      state = x86_decode_insn(&ctxt.ctxt, insn_fetch);
  ```
  And `pv_emul_virt_to_linear()` (`emul-priv-op.c:599-604`) and `decode_twobyte()` (`decode.c:782-787`):
  ```c
  if ( ctxt->addr_size < 64 )
  {
      if ( limit < bytes - 1 || offset > limit - bytes + 1 )
          rc = X86EMUL_EXCEPTION;
      *addr = (uint32_t)*addr;
  }
  ```
  ```c
  case 0x20: case 0x22: /* mov to/from cr */
      if ( s->lock_prefix && vcpu_has_cr8_legacy() )
      {
          s->modrm_reg += 8;
          s->lock_prefix = false;
      }
  ```
  Consequences:
  - `shown`: On release and debug builds alike, decoding a `LOCK`-prefixed `0f 20`/`0f 22` byte sequence dereferences `ctxt->cpu_policy == NULL` at `decode.c:783`, causing a fatal Ring-0 `#PF` in Xen (host panic / full host DoS) on SMAP-enabled hosts. (Without SMAP, reads guest address `0 + offsetof(struct cpu_policy, extd.cr8_legacy)` before rejecting the non-`0xcd` opcode at `1468`.)
  - `shown`: For any PV64 guest executing `INT $N` at `RIP >= 4 GiB`, `pv_emul_virt_to_linear()` truncates the fetch address to 32 bits (`603`), allowing deterministic single-vCPU aliasing with arbitrary decoder bytes at `(uint32_t)RIP` and breaking legitimate 64-bit `INT $N` above 4 GiB.
  - `shown`: On debug builds (`CONFIG_DEBUG=y`), decoding a VEX/XOP/EVEX prefix byte (`0xc4`, `0xc5`, `0x62`, or `0x8f` with `modrm & 0x18`) with `def_ad_bytes == 0` hits `ASSERT_UNREACHABLE()` at `decode.c:1123`.
  - `shown`: On `r43` (Xen 4.19.6-9, prior to commit `b8cdfac2be38`), the same `def_ad_bytes == 0` path also hits a release-build `BUG()` in ModRM/SIB handling (per `xsa551-4.20.patch` commit message).
  - `shown`: Also missing the XSA-551 CS descriptor check `(lma && (ar & _SEGMENT_L) && (ar & _SEGMENT_DB))` in both `pv_emulate_sw_interrupt()` (`1457`) and `pv_emulate_privileged_op()` (`1378`).

- **Preconditions under Qubes defaults:**
  - Attacker runs in a PV64 domain (every Qubes HVM qube runs a PV64 Linux stub domain with `CONFIG_XEN_PV=y` in `qubes-vmm-xen-stubdom-linux/linux/config/10-xen:5`).
  - Requires a non-`0x80` trap vector whose `trap_ctxt[N]` DPL allows the caller (`permit_softint()`). `CONFIG_IA32_EMULATION` is not set in `qubes-vmm-xen-stubdom-linux/linux/config/`, so unprivileged userspace inside a stock stubdom does not inherit a DPL-3 vector; however, the stubdom kernel (in scope under the threat model) can register any vector via `HYPERVISOR_set_trap_table` directly.
  - XSM is off (`# CONFIG_XSM is not set`); no XSM or toolstack setting blocks `HYPERVISOR_set_trap_table` or `INT $N`.
  - Host CPU has SMAP enabled (standard on modern x86-64 Qubes hosts) for guaranteed Ring-0 `#PF` panic on NULL dereference.

- **Decisive observation for a lab test:**
  Inside a throwaway PV64 guest (or stub domain kernel) running on stock Qubes `r44` (Xen 4.22.0-1) or `r43` (Xen 4.19.6-9), register a guest trap vector with DPL 1, place `INT $N` at a mapped virtual address above 4 GiB and `LOCK MOV %cr0, %eax` at the matching 32-bit truncated address, and execute the `INT $N`. Observe a fatal Xen Ring-0 page fault at `NULL + offsetof(struct cpu_policy, extd.cr8_legacy)` inside `x86emul_decode()` / `decode_twobyte()` on the Xen serial console, crashing the host. After applying XSA-551, the same execution delivers the software interrupt cleanly with no hypervisor fault.

- **Duplicate search:**
  - `git log -L :pv_emulate_sw_interrupt:xen/arch/x86/pv/emul-priv-op.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): introduced in `a934a600c4` ("x86/pv: Don't assume that INT $imm8 instructions are two bytes long", 2026-02-19), still unfixed in `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: **Matches `XSA-551` / `CVE-2026-142568`** (`E-lab-freshness/xsa/advisory-551.txt` and `xsa551-4.20.patch` on `aws`). Crucially, `meta/r44/patches.tsv` (`qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1) and `meta/r43/patches.tsv` (`qubes-vmm-xen` `release4.3` `60777e871b5a`, 4.19.6-9) **do NOT include XSA-551** (while `r43` already includes `0511-xsa537`, `0512-xsa538`, `0513/0514-xsa552`). Notably, `advisory-551.txt` contains a misleading line stating `"Only HVM and PVH guests can leverage the vulnerability"` (inverted from PV guests; Qubes HVM stubdoms are PV64 and remain exposed).
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `pv_emulate_sw_interrupt`.

- **`r43` comparison:**
  `r43` (`xen/arch/x86/pv/emul-priv-op.c:1414-1450`) has the **exact same vulnerable `pv_emulate_sw_interrupt()` code** (missing both `cpu_policy` and `addr_size`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/pv/emul-priv-op.c:pv_emulate_sw_interrupt` and `query "call x86_decode_insn without initializing cpu_policy or addr_size"` plus grep of all `x86_decode_insn()` callers in `r44`:
    - `xen/arch/x86/pv/emul-gate-op.c:163-205` (`pv_emulate_gate_op`): **same NULL `cpu_policy` bug** (sets `addr_size` at line `203`, but leaves `ctxt.ctxt.cpu_policy == NULL` before `x86_decode_insn` at `205`; fixed by `xsa551-4.20.patch`). Unreachable under Qubes defaults because `traps.c:1453` gates it on `is_pv_32bit_vcpu(v)` and `CONFIG_PV32` is off.
    - `xen/arch/x86/pv/emul-priv-op.c:1360-1393` (`pv_emulate_privileged_op`): properly initializes both `cpu_policy` (`1372`) and `addr_size` (`1391`); only lacks the XSA-551 `(lma && L && DB)` descriptor rejection at `1378`.
    - `xen/arch/x86/hvm/svm/emulate.c:55,113` (`svm_get_insn_len`, `svm_get_task_switch_insn_len`): both call `hvm_emulate_init_once()` (`hvm/emulate.c:2944`, sets `cpu_policy`) and `hvm_emulate_init_per_insn()` (`2957-2966`, sets `addr_size`). Clean.
    - `xen/arch/x86/pv/ro-page-fault.c:341` (`pv_ro_page_fault`): uses `x86_emulate()` and initializes `cpu_policy`, but assumes 64-bit `addr_size` for PV64 without reading CS descriptor (addressed in `xsa551-4.20.patch`).

- **Optional features / modes / parameters:**
  - PV64 stub domains: Qubes default ON for all HVM qubes (`qubes-vmm-xen-stubdom-linux/linux/config/10-xen:5`, `CONFIG_XEN_PV=y`; `qubes-core-admin` spawns `<vm>-dm` stubdomains). Guest cannot disable; attacker in stubdom inherits it.
  - `CONFIG_PV`: Qubes `xen/.config` has `CONFIG_PV=y`. Guest cannot change.
  - `CONFIG_IA32_EMULATION` in stubdom kernel: not set in `qubes-vmm-xen-stubdom-linux/linux/config/`; stubdom kernel can register any vector via `HYPERVISOR_set_trap_table` directly.
  - Host SMAP: enabled by default on SMAP-capable x86-64 CPUs unless `smap=off` on Xen cmdline (not set in `qubes-vmm-xen/xen.spec.in`); guest cannot change.

- **Ratings:**
  - `defect: high` — Uninitialized `cpu_policy` (`NULL`) and `addr_size` (`0`) cause an unconditional Xen Ring-0 NULL pointer dereference (known XSA-551 / CVE-2026-142568, unpatched in both Qubes `r44` and `r43`).
  - `trigger under Qubes defaults: high` — Every HVM qube in Qubes OS runs a PV64 stub domain; stubdom kernel code triggers a deterministic single-vCPU host panic with no race and no special config.

---

## LEAD X44-0087-02 | xen/arch/x86/pv/emul-priv-op.c:555 | `read_segment()` reads `MSR_GS_BASE` without checking `opt_fred`, returning the guest's inactive GS base under FRED

- **Path from attacker to line:**
  1. PV64 guest executes a `%gs:`-prefixed `OUTS` instruction (`0x65 0x6e` or `0x65 0x6f`) while `guest_io_okay()` succeeds (guest's own IOPL or `iobmp` permits the port; no hardware `admin_io_okay()` permission is needed).
  2. Hardware raises `#GP` with `error_code == 0` -> `do_general_protection()` (`xen/arch/x86/traps.c:1461`) -> `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1360,1393`).
  3. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1879`) calls `priv_op_ops.rep_outs()` -> `rep_outs()` (`emul-priv-op.c:684,702`) calls `read_segment(x86_seg_gs, &sreg, ctxt)`.
  4. `read_segment()` (`emul-priv-op.c:554-556`) reads `reg->base = read_gs_base();` without checking `opt_fred`.

- **Attacker control and what goes wrong:**
  Under FRED (`opt_fred == 1`), hardware automatically swaps `MSR_GS_BASE` and `MSR_SHADOW_GS_BASE` on Ring 3 -> Ring 0 entry (`xen/arch/x86/domain.c:1825,1983,1988`; `xen/arch/x86/pv/domain.c:528-541`; `emul-priv-op.c:929-930,1098-1102`). Inside Xen Ring 0 under FRED, `MSR_SHADOW_GS_BASE` holds the guest's active GS base, while `MSR_GS_BASE` (`read_gs_base()`) holds the guest's **inactive** GS base (`gs_base_user` when guest was in kernel mode; `gs_base_kernel` when guest was in user mode).

  Quoted vulnerable code (`xen/arch/x86/pv/emul-priv-op.c:551-557`):
  ```c
        case x86_seg_fs:
            reg->base = read_fs_base();
            break;
        case x86_seg_gs:
            reg->base = read_gs_base();
            break;
  ```
  Contrast with `read_msr()` in the same file (`emul-priv-op.c:926-931`), updated by commit `9ea7d7f939`:
  ```c
    case MSR_GS_BASE:
        if ( !cp->extd.lm )
            break;
        /* Under FRED, GS is automatically swapped on privilege change. */
        *val = opt_fred ? rdmsr(MSR_SHADOW_GS_BASE) : read_gs_base();
        return X86EMUL_OKAY;
  ```
  Consequences:
  - `shown`: When a PV64 guest kernel executes `gs: outs` under FRED, `rep_outs()` computes `addr = gs_base_user + offset` instead of `gs_base_kernel + offset`, reading the wrong guest memory or faulting.
  - `shown`: When a PV64 guest user-mode task (if granted I/O access via IOPL=3 or `iobmp`) executes `gs: outs` under FRED, `rep_outs()` computes `addr = gs_base_kernel + offset` instead of `gs_base_user + offset`. On a page fault at `emul-priv-op.c:729-733`, Xen injects `#PF` with `CR2 = gs_base_kernel + offset`.
  - `inferred`: If the guest kernel delivers `CR2` to userspace via `siginfo_t->si_addr` on `SIGSEGV`, an unprivileged Ring-3 task with I/O permission learns the guest kernel's per-CPU `gs_base_kernel` (intra-guest KASLR leak). No hypervisor memory is accessed because `pv_emul_virt_to_linear()` (`724`) still enforces `__addr_ok(*addr)`.

- **Preconditions under Qubes defaults:**
  - Requires Xen 4.22+ (`r44` / Qubes 4.4) running with FRED active (`opt_fred == 1`).
  - Per `xen/arch/x86/traps-setup.c:394-395`, `opt_fred` defaults to `1` on FRED-capable AMD CPUs (`(boot_cpu_data.x86_vendor == X86_VENDOR_AMD) && !pv_shim`) and `0` on Intel unless `fred=1` is passed on the Xen command line.
  - Requires a PV64 domain (Qubes HVM stub domains are PV64) executing `gs: outs` with `guest_io_okay()` passing. For the intra-guest KASLR disclosure, additionally requires the guest kernel to grant Ring-3 I/O access (`ioperm`/`iopl`).
  - XSM is off; no XSM check applies.

- **Decisive observation for a lab test:**
  On Xen 4.22 (`r44`) booted with FRED active (`opt_fred == 1`), in a PV64 guest with distinct `gs_base_kernel` and `gs_base_user` values, execute `gs: outsb` with `RSI = 0` and an unmapped address at the inactive GS base while the active GS base is mapped (or vice versa). Observe `#PF` injected with `CR2 == inactive_gs_base` (instead of succeeding on `active_gs_base`), whereas with `opt_fred ? rdmsr(MSR_SHADOW_GS_BASE) : read_gs_base()` the read uses `active_gs_base`.

- **Duplicate search:**
  - `git log -L :read_segment:xen/arch/x86/pv/emul-priv-op.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`): untouched by commit `9ea7d7f939` ("x86/pv: Adjust GS handling for FRED mode", 2025-08-11); still unfixed at line `556` of `dev-qubes` `119f9b8f47`.
  - `xsa-history.tsv`: no XSA covers this defect.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits.

- **`r43` comparison:**
  `r43` (Xen 4.19.6-9) does not implement FRED (`opt_fred` does not exist in `r43`), so `r43` is not affected.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/pv/emul-priv-op.c:read_segment`, `query "read GS segment base without checking opt_fred FRED mode"`, and grep of every `read_gs_base()` call in `r44`:
    - `xen/arch/x86/pv/emul-priv-op.c:930` (`read_msr`): checks `opt_fred`. Clean.
    - `xen/arch/x86/pv/domain.c:526,533` (`toggle_guest_mode`): checks `opt_fred` and swaps with `rdmsr(MSR_SHADOW_GS_BASE)`. Clean.
    - `xen/arch/x86/pv/misc-hypercalls.c:216,253` (`do_set_segment_base`, `SEGBASE_GS_USER_SEL`): intentionally reads inactive GS after `if (!opt_fred) swapgs`. Clean.
    - `xen/arch/x86/domain.c:1825,1983,1988` (`load_segments`, `save_segments`): checks `opt_fred`. Clean.
    - `xen/arch/x86/hvm/emulate.c:2241` (`hvmemul_read_segment`): HVM uses VMCS/VMCB segment cache, unaffected by host FRED. Clean.

- **Optional features / modes / parameters:**
  - `opt_fred` (Xen cmdline `fred=`): Qubes `qubes-vmm-xen/xen.spec.in` does not set `fred=`. Xen default in `xen/arch/x86/traps-setup.c:387-395` is `1` on FRED-capable AMD CPUs (`!pv_shim`), `0` on Intel CPUs (requires `fred=1`) and `0` on CPUs lacking `cpu_has_fred`. Guest cannot change it.
  - PV64 stub domains: Qubes default ON for HVM qubes (`CONFIG_XEN_PV=y`).

- **Ratings:**
  - `defect: high` — Unambiguous omission from commit `9ea7d7f939`, breaking `gs: outs` emulation and exposing `gs_base_kernel` to Ring-3 userspace with I/O permission under FRED.
  - `trigger under Qubes defaults: low` — Requires Qubes 4.4 (`r44`) on FRED-capable AMD hardware (or Intel with `fred=1`), and has intra-guest impact only (no Xen breakout or host DoS).

---

## LEAD X44-0087-03 | xen/arch/x86/pv/emul-priv-op.c:197 | `guest_io_okay()` injects wrong `#PF` CR2 (`addr + bytes - rc`) on a 2-byte I/O bitmap copy fault

- **Path from attacker to line:**
  1. PV64 guest registers an I/O permission bitmap via `PHYSDEVOP_set_iobitmap` (`xen/arch/x86/physdev.c:450-467`), leaving `iopl_ok()` false.
  2. Guest executes a 1-byte (`inb`/`outb`/`insb`/`outsb`, `bytes == 1`) or 4-byte (`inl`/`outl`/`insd`/`outsd`, `bytes == 4`) I/O instruction for a port with `(port + bytes) <= v->arch.pv.iobmp_nr`, where `v->arch.pv.iobmp.p + (port >> 3)` (or its second byte) is unmapped.
  3. `#GP` -> `do_general_protection()` (`traps.c:1461`) -> `pv_emulate_privileged_op()` (`emul-priv-op.c:1393`) -> `x86_emulate()` -> `read_io()` (`372`) / `write_io()` (`480`) / `rep_ins()` (`631`) / `rep_outs()` (`698`) -> `guest_io_okay()` (`165-199`).

- **Attacker control and what goes wrong:**
  The guest controls `v->arch.pv.iobmp`, `v->arch.pv.iobmp_nr`, the I/O port, the I/O operand width `bytes` (`1`, `2`, or `4`), and the page-table mappings of `iobmp`.

  Quoted vulnerable code (`xen/arch/x86/pv/emul-priv-op.c:180-199`):
  ```c
    if ( (port + bytes) <= v->arch.pv.iobmp_nr )
    {
        const void *__user addr = v->arch.pv.iobmp.p + (port >> 3);
        uint16_t mask;
        int rc;

        /* Grab permission bytes from guest space. */
        if ( user_mode )
            toggle_guest_pt(v);

        rc = __copy_from_guest_pv(&mask, addr, 2);

        if ( user_mode )
            toggle_guest_pt(v);

        if ( rc )
        {
            x86_emul_pagefault(0, (unsigned long)addr + bytes - rc, ctxt);
            return X86EMUL_EXCEPTION;
        }
  ```
  Line `190` copies `2` bytes (`sizeof(mask)`), so `rc` is the uncopied residual out of `2` (`rc` in `{1, 2}`), not out of `bytes`. Line `197` mistakenly uses `bytes` (the I/O access size `1`, `2`, or `4`) instead of `2`:
  - `shown`: For `bytes == 1`, if byte 0 faults (`rc == 2`), CR2 is computed as `addr - 1` (wrong page if `addr` is page-aligned; wraps to `0xffffffffffffffff` if `addr == 0`). If byte 1 faults (`rc == 1`, e.g., `addr` ends in `0xfff` and `addr + 1` is unmapped), CR2 is computed as `addr` (the mapped page instead of `addr + 1`).
  - `shown`: For `bytes == 4`, if byte 0 faults (`rc == 2`), CR2 is `addr + 2` (wrong page if `addr` ends in `0xffe`/`0xfff`; non-canonical `0x0000800000000001` if `addr == 0x00007fffffffffff`). If byte 1 faults (`rc == 1`), CR2 is `addr + 3`.
  - `shown`: `pv_inject_event()` (`xen/arch/x86/pv/traps.c:60-63`) writes `event->cr2` only to `curr->arch.pv.ctrlreg[2]` and `arch_set_cr2(curr, event->cr2)` (guest-visible state only), so there is no hypervisor memory corruption, host DoS, or cross-domain impact.

- **Preconditions under Qubes defaults:**
  - PV64 domain (Qubes HVM stub domains are PV64) calling `PHYSDEVOP_set_iobitmap` (permitted for all PV guests in `xen/arch/x86/physdev.c:450`).
  - XSM is off; no extra boot option required.

- **Decisive observation for a lab test:**
  In a PV64 guest with `iopl == 0`, register an unmapped address `A` (page-aligned, e.g., `0x10000`) via `PHYSDEVOP_set_iobitmap` with `nr_ports = 64` and execute a 1-byte `inb` and a 4-byte `inl` to port `0`. Observe the `#PF` handler receiving `CR2 = A - 1` (`0xffff`) for `inb` and `CR2 = A + 2` (`0x10002`) for `inl`, instead of `CR2 = A` (`0x10000`).

- **Duplicate search:**
  - `git log -L :guest_io_okay:xen/arch/x86/pv/emul-priv-op.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`): still present verbatim at line `198` (`x86_emul_pagefault(0, (unsigned long)addr + bytes - rc, ctxt);`).
  - `xsa-history.tsv`: not covered by any XSA.
  - Tracker grep (`/srv/qubes-lab/tracker`): zero hits for `guest_io_okay`.

- **`r43` comparison:**
  `r43` (`xen/arch/x86/pv/emul-priv-op.c:193`) has the exact same code (`addr + bytes - rc`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/pv/emul-priv-op.c:guest_io_okay` and `query "copy from guest memory and compute page fault CR2 address on partial copy failure"`:
    - `xen/arch/x86/pv/emul-priv-op.c:664-665` (`rep_ins`), `732` (`rep_outs`), `1332` (`insn_fetch`): all copy `bytes_per_rep` / `bytes` and compute `addr + bytes_per_rep - rc` / `addr + bytes - rc`. Clean.
    - `xen/arch/x86/pv/ro-page-fault.c:42-44` (`ptwr_emulated_read`), `55-59` (`ptwr_emulated_insn_fetch`): both copy `bytes` and compute `addr + bytes - rc` / `offset + bytes - rc`. Clean.
    - `xen/arch/x86/pv/emul-inv-op.c:27,38` (`emulate_forced_invalid_op`): copies `sizeof(sig)` / `sizeof(instr)` and computes `eip + sizeof(...) - rc`. Clean.
    - `xen/arch/x86/pv/emul-gate-op.c:295-299,363-366`: copies `sizeof(value)` / `sizeof(parm)` and computes `(stkp + 1) - rc` / `(ustkp + 1) - rc`. Clean.

- **Optional features / modes / parameters:**
  - `PHYSDEVOP_set_iobitmap`: always enabled for PV domains (`CONFIG_PV=y` in Qubes `xen/.config`). Guest kernel controls its own `iobmp` and `iobmp_nr`.

- **Ratings:**
  - `defect: medium` — Clear copy-length mismatch (`bytes` vs `2`) injecting corrupted `#PF` CR2 addresses for every faulting 1-byte and 4-byte I/O bitmap lookup.
  - `trigger under Qubes defaults: medium` — Trivially triggerable by any PV64 stub domain, but impact is limited to wrong `#PF` CR2 delivered to the calling guest itself (no Xen or cross-domain security impact).

---

## LEAD X44-0087-04 | xen/arch/x86/pv/emul-priv-op.c:766 | `read_cr()` indexes `curr->arch.pv.ctrlreg[reg]` with guest-controlled `reg` without `array_access_nospec()`

- **Path from attacker to line:**
  1. PV64 guest kernel executes `MOV %crN, reg` (`0f 20 /r`) with `REX.R=1` (`reg` in `8..15`) or `LOCK` + `REX.R=1` on AMD with `cr8_legacy` (`reg` in `16..23`, via `decode.c:783-785`).
  2. Hardware raises `#GP` -> `do_general_protection()` (`traps.c:1461`) -> `pv_emulate_privileged_op()` (`emul-priv-op.c:1393`) -> `x86_emulate()` (`x86_emulate.c:2086`, passes `modrm_reg` as `reg`) -> `read_cr(reg, &val, ctxt)` (`emul-priv-op.c:753-767`).

- **Attacker control and what goes wrong:**
  The guest controls `reg` in `[0..15]` (or `[0..23]` on AMD with `cr8_legacy`). `curr->arch.pv.ctrlreg` is `unsigned long ctrlreg[8]` (`xen/arch/x86/include/asm/domain.h:547`).

  Quoted code (`xen/arch/x86/pv/emul-priv-op.c:753-768`):
  ```c
  static int cf_check read_cr(
      unsigned int reg, unsigned long *val, struct x86_emulate_ctxt *ctxt)
  {
      const struct vcpu *curr = current;

      switch ( reg )
      {
      case 0: /* Read CR0 */
          *val = (read_cr0() & ~X86_CR0_TS) | curr->arch.pv.ctrlreg[0];
          return X86EMUL_OKAY;

      case 2: /* Read CR2 */
      case 4: /* Read CR4 */
          *val = curr->arch.pv.ctrlreg[reg];
          return X86EMUL_OKAY;
  ```
  Xen's own `hvm_mov_from_cr()` (`xen/arch/x86/hvm/hvm.c:2231-2238`, hardened in commit `f178a00c3017`) uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)` in an identical `switch (cr)` block to prevent Spectre v1 speculative out-of-bounds indexing when `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.
  - `shown`: `read_cr()` omits `array_access_nospec()` on `curr->arch.pv.ctrlreg[reg]` (`766`).
  - `shown`: Inspecting `struct pv_vcpu` (`xen/arch/x86/include/asm/domain.h:547-609`), indices `8..23` (`+0..+120` bytes past `ctrlreg[8]`) remain entirely within the calling vCPU's own guest-owned `struct pv_vcpu` fields (`event_callback_eip` through `pending_system_time`), not Xen-private pointers or another domain's memory.

- **Preconditions under Qubes defaults:**
  - PV64 domain (Qubes HVM stub domains) executing `MOV %crN, reg` from guest kernel mode (`mode_ring0()`).
  - Qubes `xen/.config` enables `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.
  - XSM is off.

- **Decisive observation for a lab test:**
  Check compiled `read_cr()` disassembly in Qubes `xen-syms`: confirm whether the compiler emits an indexed load `curr->arch.pv.ctrlreg[reg]` on the `case 2`/`case 4` path without an LFENCE or `sbb`/`and` index-masking sequence (`array_index_nospec`), unlike `hvm_mov_from_cr()`.

- **Duplicate search:**
  - `git log` in `/srv/qubes-lab/repos/xen` (`dev-qubes` `119f9b8f47`): `read_cr()` line `766` still lacks `array_access_nospec()`.
  - `xsa-history.tsv`: no XSA covers `read_cr()` speculative hardening.
  - Tracker grep (`/srv/qubes-lab/tracker`): **noted as an out-of-chunk sibling** in `/srv/qubes-lab/tracker/work/XF44-0032/SUMMARY.md:18` and `FINDINGS.md:172` (sibling of `X44-0032-02` in `hvmemul_read_cr`).

- **`r43` comparison:**
  `r43` (`xen/arch/x86/pv/emul-priv-op.c:761`) has the exact same code.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/pv/emul-priv-op.c:read_cr` and `query "read guest control register indexed by guest register number without array_access_nospec"`:
    - `xen/arch/x86/hvm/emulate.c:2317` (`hvmemul_read_cr`): **same missing `array_access_nospec()`** on `curr->arch.hvm.guest_cr[reg]` (already logged as `X44-0032-02`).
    - `xen/arch/x86/hvm/hvm.c:2237` (`hvm_mov_from_cr`): properly uses `array_access_nospec(curr->arch.hvm.guest_cr, cr)`. Clean.
    - `xen/arch/x86/pv/emul-priv-op.c:796` (`write_cr`): only indexes literal constants `0`, `2`, `4`. Clean.
    - `xen/arch/x86/pv/emulate.c:93` (`pv_get_reg`): switches on MSR index, no array indexing. Clean.

- **Optional features / modes / parameters:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY`: Qubes `xen/.config` has `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`. Guest cannot change.
  - `cr8_legacy` (extends `reg` from `15` to `23`): AMD CPUID feature bit, default exposed on AMD CPUs; guest cannot enable if absent.

- **Ratings:**
  - `defect: low` — Missing `array_access_nospec()` hardening inconsistent with `hvm_mov_from_cr()`, but speculative OOB indices (`<= 23`) only reach the calling vCPU's own guest-visible `struct pv_vcpu` fields.
  - `trigger under Qubes defaults: low` — Reachable from PV64 stub domains, with no cross-domain or Xen-secret leakage demonstrated within the `+120`-byte reach.
