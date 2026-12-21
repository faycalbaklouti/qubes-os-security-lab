# Findings — X43-0027 (`xen/arch/x86/pv/emul-priv-op.c:1-1460`)

Tree audited: `r43` (Xen 4.19.6 + Qubes `release4.3` patch queue at rel 9).

---

## LEAD X43-0027-01 | xen/arch/x86/pv/emul-priv-op.c:1418 | pv_emulate_sw_interrupt leaves addr_size=0 and cpu_policy=NULL before x86_decode_insn, crashing the host (duplicate of XSA-551, unpatched in r43 and r44)

### Path from attacker to the line
1. PV64 guest triggers `#GP` with `X86_XEC_IDT` set (`INT $N` where guest's `trap_ctxt[N]` permits software interrupt per `permit_softint()`).
2. `do_general_protection()` (`xen/arch/x86/traps.c:1261`, lines 1296–1304): checks `regs->error_code & X86_XEC_IDT`, reads `vector = regs->error_code >> 3`, checks `permit_softint(TI_GET_DPL(ti), v, regs)`, and calls `pv_emulate_sw_interrupt(regs)`.
3. `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1414–1433`): initializes `struct priv_op_ctxt ctxt` with `ctxt.ctxt.addr_size == 0` and `ctxt.ctxt.cpu_policy == NULL`, reads CS descriptor (`ctxt.cs.base = 0`, `ctxt.cs.limit = ~0UL` for 64-bit CS via `pv/emulate.c:61–65`), and calls `x86_decode_insn(&ctxt.ctxt, insn_fetch)`.
4. `x86_decode_insn()` (`xen/arch/x86/x86_emulate/decode.c:22–38`) -> `x86emul_decode()` (`decode.c:1005–1125`) calls `insn_fetch()` (`emul-priv-op.c:1280–1296`) -> `pv_emul_virt_to_linear()` (`emul-priv-op.c:584–608`).

### What the attacker controls and what goes wrong
`pv_emulate_sw_interrupt()` omits both `ctxt.ctxt.addr_size` and `ctxt.ctxt.cpu_policy` (compare with `pv_emulate_privileged_op()` at lines 1345 and 1364):

```c
/* xen/arch/x86/pv/emul-priv-op.c:1414-1435 */
void pv_emulate_sw_interrupt(struct cpu_user_regs *regs)
{
    struct vcpu *curr = current;
    struct domain *currd = curr->domain;
    struct priv_op_ctxt ctxt = {
        .ctxt.regs = regs,
        .ctxt.lma = !is_pv_32bit_domain(currd),
    };
    struct x86_emulate_state *state;
    uint8_t vector = regs->error_code >> 3;
    unsigned int len, ar;

    if ( !pv_emul_read_descriptor(regs->cs, curr, &ctxt.cs.base,
                                  &ctxt.cs.limit, &ar, 1) ||
         !(ar & _SEGMENT_S) ||
         !(ar & _SEGMENT_P) ||
         !(ar & _SEGMENT_CODE) )
        goto error;

    state = x86_decode_insn(&ctxt.ctxt, insn_fetch);
```

Inside `x86emul_decode()` (`xen/arch/x86/x86_emulate/decode.c:1023–1024, 1115–1125`):
```c
    s->op_bytes = def_op_bytes = ad_bytes = def_ad_bytes =
        ctxt->addr_size / 8;
...
    if ( d & ModRM )
    {
        s->modrm = insn_fetch_type(uint8_t);
        s->modrm_mod = (s->modrm & 0xc0) >> 6;

        if ( !s->ext && ((b & ~1) == 0xc4 || (b == 0x8f && (s->modrm & 0x18)) ||
                         b == 0x62) )
            switch ( def_ad_bytes )
            {
            default:
                BUG(); /* Shouldn't be possible. */
```

And inside `pv_emul_virt_to_linear()` (`xen/arch/x86/pv/emul-priv-op.c:592–599`):
```c
    *addr = base + offset;

    if ( ctxt->addr_size < 64 )
    {
        if ( limit < bytes - 1 || offset > limit - bytes + 1 )
            rc = X86EMUL_EXCEPTION;
        *addr = (uint32_t)*addr;
    }
```

And inside `decode_twobyte()` (`xen/arch/x86/x86_emulate/decode.c:778–779`):
```c
    case 0x20: case 0x22: /* mov to/from cr */
        if ( s->lock_prefix && vcpu_has_cr8_legacy() )
```
where `vcpu_has_cr8_legacy()` expands to `ctxt->cpuid->extd.cr8_legacy` (`private.h:541`, aliasing `ctxt->cpu_policy` in `x86_emulate.h:560–563`).

Consequences:
- **shown (deterministic 32-bit RIP truncation, no race required):** Because `ctxt.ctxt.addr_size == 0 < 64` while 64-bit CS has `limit == ~0UL`, `pv_emul_virt_to_linear()` truncates `offset` (`regs->rip`) to `(uint32_t)regs->rip`. When a PV64 guest executes `INT $N` at any 64-bit address `RIP >= 4 GiB` while mapping arbitrary bytes at `(uint32_t)RIP`, `insn_fetch()` deterministically feeds those arbitrary bytes from `(uint32_t)RIP` into `x86emul_decode()` on a single vCPU without needing a code-modification race.
- **shown (host `BUG()` panic in release builds):** Because `def_ad_bytes == 0`, feeding `0xc4`, `0xc5`, or `0x62` followed by any ModRM byte (all have `ModRM` set in `opcode_table[]` at `decode.c:104, 159`), or `0x8f` (`decode.c:130`) with `(modrm & 0x18) != 0`, enters `switch ( def_ad_bytes )` and executes `BUG()` (`ud2`) at `decode.c:1125`, immediately panicking the entire host even on release builds (`# CONFIG_DEBUG is not set`).
- **shown (NULL pointer dereference in Xen ring 0):** Feeding `0xf0 0x0f 0x20 <modrm>` reaches `vcpu_has_cr8_legacy()` (`decode.c:779`), dereferencing `ctxt->cpu_policy == NULL` in ring 0 (with SMAP active on modern CPUs, an immediate fatal `#PF` host panic; without SMAP, reads guest page 0).
- **shown (functional breakage of legitimate 64-bit `INT $N`):** Any PV64 guest executing a permitted `INT $N` above 4 GiB has its instruction fetched from `(uint32_t)RIP` instead of `RIP`, failing with `#GP`.
- **shown (related CS descriptor check in `pv_emulate_privileged_op`):** `pv_emulate_privileged_op()` (`emul-priv-op.c:1347–1352`) also omits rejecting a CS descriptor with both `_SEGMENT_L` and `_SEGMENT_DB` set (fixed alongside `pv_emulate_sw_interrupt()` in XSA-551).

### Preconditions under Qubes defaults
- Domain type: PV64 domain. Under Qubes OS defaults, AppVMs are PVH, while every HVM qube (`sys-net`, `sys-usb`, Windows/Linux HVMs) runs a **PV64 Linux stub domain** (`linux-stubdom` defaults to `True` in `qubes-core-admin/templates/libvirt/xen.xml:196`, built with `CONFIG_64BIT=y` and `CONFIG_XEN_PV=y` in `qubes-vmm-xen-stubdom-linux/linux/config/05-base, 10-xen`).
- Privilege inside the PV64 guest: Requires a `trap_ctxt[vector]` entry where `permit_softint(TI_GET_DPL(ti), v, regs)` passes (excluding vectors 3, 4, and the `INT $0x80` fast path). Because `qubes-vmm-xen-stubdom-linux/linux/config/05-base` does not enable `CONFIG_IA32_EMULATION` and runs QEMU with `-sandbox on,...` (`rootfs/init:133`), triggering this from a compromised QEMU in a stub domain requires stubdom kernel-level code execution (to call `HYPERVISOR_set_trap_table` and execute `INT $N`) or a user-configured PV64 qube where the attacker controls the guest kernel.
- Config / XSM: `CONFIG_PV=y`, `CONFIG_XSM` off, `CONFIG_DEBUG` off; no special Xen command-line options needed.
- Could not establish: Whether any non-`0x80` trap vector with DPL 3 is registered by default in the shipped `qemu-stubdom-linux-kernel` binary (config fragments indicate none, so guest kernel execution in the stubdom is assumed required).

### Decisive observation for a lab test
In an isolated throwaway PV64 guest running on `r43` (Xen `4.19.6-9` release build), after registering a non-`0x80` trap vector with `DPL >= 1` via `HYPERVISOR_set_trap_table`, placing `0xc4 0xc0` (or `0xf0 0x0f 0x20 0xc0`) at a mapped address `VA_low < 4 GiB` and executing `INT $N` at `VA_high = VA_low + 0x100000000` causes Xen to panic the host with `Xen BUG at arch/x86/x86_emulate/decode.c:1125` (or a ring-0 `#PF` at `CR2=0x...` inside `x86emul_decode` for `0xf0 0x0f 0x20 0xc0`). On a patched hypervisor (with XSA-551 applied), `insn_fetch()` reads from `VA_high` (`0xcd N`), `addr_size == 64`, `cpu_policy != NULL`, and the software interrupt is delivered normally without crashing Xen.

### Duplicate search
- **Duplicate of XSA-551 / CVE-2026-142568** (`x86/pv: Always provide addr_size and policy for emulation`, upstream commit `2bd1a40c2a34`, 4.19 backport `43da705865`, published 2026-12-11).
- `xsa-history.tsv`: lists `XSA-551:2bd1a40c2a34(+6)` for `xen/arch/x86/pv/emul-priv-op.c`, `ro-page-fault.c`, and `decode.c`.
- Upstream `QubesOS/xen` `dev-qubes` (`/srv/qubes-lab/repos/xen`): `git log -L :pv_emulate_sw_interrupt:xen/arch/x86/pv/emul-priv-op.c` shows only the introducing commit `a934a600c454` (Feb 19 2026); XSA-551 (`2bd1a40c2a34`) is not merged there yet.
- Shipped Qubes `r43` (`4.19.6-9`): **UNPATCHED** (`meta/r43/patches.tsv` does not contain XSA-551).
- Tracker (`/srv/qubes-lab/tracker`): already tracked as `#11327` (`11327-05-xen-419-pv-sw-interrupt-addr-size.patch`), `E-lab-freshness/advisories-since.md:25`, `EXP-U24-ver/.../xsa-spotcheck-148.txt:33`, and `XV-008/SUMMARY.md:11` (`X44-0073-01` / `X44-0074-01`).

### Comparison with r44
`r44` (`xen/arch/x86/pv/emul-priv-op.c:1441–1477`) has the **exact same unpatched `pv_emulate_sw_interrupt()`** (omits `ctxt.ctxt.addr_size` and `ctxt.ctxt.cpu_policy`). Note that Xen 4.20+ replaced `BUG()` in `decode.c:1125` with `ASSERT_UNREACHABLE()`, but the `NULL` `ctxt->cpu_policy` dereference at `decode.c:779` still crashes `r44` release builds.

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/emul-priv-op.c:pv_emulate_sw_interrupt` top hits checked:
  - `pv_emulate_privileged_op` (`emul-priv-op.c:1333`): sets both `cpu_policy` (1345) and `addr_size` (1364), missing `L && DB` CS check (covered by XSA-551).
  - `emulate_forced_invalid_op` / `pv_emulate_invalid_op` (`pv/emul-inv-op.c:14–71`): does not invoke `x86_decode_insn()`.
  - `svm_emul_swint_injection` (`hvm/svm/svm.c:1163`): HVM SVM path, delegates instruction length to `svm_get_insn_len()`.
- `xenidx.py query --tree r43 "call x86_decode_insn with uninitialized addr_size or cpu_policy in x86_emulate_ctxt"` + direct grep for all `x86_decode_insn` callers checked:
  - `pv_emulate_gate_op` (`xen/arch/x86/pv/emul-gate-op.c:165, 201–203`): sets `ctxt.ctxt.addr_size` (32 or 16) but **also leaves `ctxt.ctxt.cpu_policy == NULL`** (variant fixed in XSA-551; unreachable under Qubes defaults because `CONFIG_PV32` is off).
  - `svm_get_insn_len` / `svm_get_task_switch_insn_len` (`xen/arch/x86/hvm/svm/emulate.c:74–76, 119–121`): call `hvm_emulate_init_once()` (`hvm/emulate.c:2999`, sets `cpu_policy`) and `hvm_emulate_init_per_insn()` (sets `addr_size`). Clean.

### Feature / mode defaults under Qubes OS
- PV64 stub domains for HVM qubes: enabled by default (`vm.features.check_with_template('linux-stubdom', True)` in `qubes-core-admin/templates/libvirt/xen.xml:196`; `CONFIG_XEN_PV=y`, `CONFIG_64BIT=y` in `qubes-vmm-xen-stubdom-linux/linux/config/05-base, 10-xen`). Guest cannot change domain type.
- `CONFIG_PV=y`, `CONFIG_PV32` off, `CONFIG_XSM` off, `CONFIG_DEBUG` off (`xen/.config`, `qubes-vmm-xen/xen.spec.in:25`). Guest cannot change these.
- `trap_ctxt[vector]` DPL/address: controllable by PV64 guest kernel via `HYPERVISOR_set_trap_table` (`pv/callback.c:340`).

### Ratings
- `defect: high` — Uninitialized mandatory `addr_size` and `cpu_policy` fields in `x86_emulate_ctxt` cause both deterministic `BUG()` panic (`decode.c:1125`) and `NULL` pointer dereference (`decode.c:779`) in Xen ring 0, already assigned XSA-551 / CVE-2026-142568 and still unpatched in `r43` and `r44`.
- `trigger under Qubes defaults: medium` — Reachable on default Qubes OS 4.3 (`r43`) and 4.4 (`r44`) builds from any PV64 guest kernel (such as a compromised PV64 HVM stub domain kernel or a user-configured PV qube), but requires guest-kernel privilege inside the stub domain rather than QEMU userspace alone.

---

## LEAD X43-0027-02 | xen/arch/x86/pv/emul-priv-op.c:1029 | read_msr() early-boot fallback lets any PV64 guest execute physical rdmsr_safe() on arbitrary host MSRs by clearing its #GP handler

### Path from attacker to the line
1. PV64 guest kernel calls `HYPERVISOR_set_trap_table(NULL)` (`xen/arch/x86/pv/callback.c:340–352`), zeroing `curr->arch.pv.trap_ctxt[X86_EXC_GP].address`.
2. Guest kernel executes `RDMSR` with arbitrary 32-bit `ECX` (`reg` with `(reg >> 16) != 0x4000`), trapping `#GP(0)`.
3. `do_general_protection()` (`xen/arch/x86/traps.c:1315`) -> `pv_emulate_privileged_op()` (`emul-priv-op.c:1333, 1366`) -> `x86_emulate()` (`x86_emulate.c:3830`) -> `read_msr()` (`emul-priv-op.c:875, 885–891, 1028–1036`).

### What the attacker controls and what goes wrong
`read_msr()` invokes `guest_rdmsr()` first, and if `guest_rdmsr()` explicitly denies an MSR with `X86EMUL_EXCEPTION` (`goto gp_fault;`), `read_msr()` jumps to `done:` instead of returning. At `done:`, if the guest has no `#GP` handler registered, Xen executes a physical `rdmsr_safe(reg, tmp)` on the host CPU for ANY 32-bit `reg` outside `0x4000xxxx`:

```c
/* xen/arch/x86/pv/emul-priv-op.c:885-891 */
    if ( (ret = guest_rdmsr(curr, reg, val)) != X86EMUL_UNHANDLEABLE )
    {
        if ( ret == X86EMUL_EXCEPTION )
            x86_emul_hw_exception(X86_EXC_GP, 0, ctxt);

        goto done;
    }
...
/* xen/arch/x86/pv/emul-priv-op.c:1028-1039 */
 done:
    if ( ret != X86EMUL_OKAY && !curr->arch.pv.trap_ctxt[X86_EXC_GP].address &&
         (reg >> 16) != 0x4000 && !rdmsr_safe(reg, tmp) )
    {
        gprintk(XENLOG_WARNING, "faking RDMSR 0x%08x\n", reg);
        *val = 0;
        x86_emul_reset_event(ctxt);
        ret = X86EMUL_OKAY;
    }
    else if ( warn )
        gdprintk(XENLOG_WARNING, "RDMSR 0x%08x unimplemented\n", reg);

    return ret;
```

Consequences:
- **shown (arbitrary physical `rdmsr_safe()` execution bypassing `msr_relaxed == false` and `guest_rdmsr()` denials):** Unlike `write_msr()` (which returns immediately at line 1057 after `guest_wrmsr()`) and unlike HVM (`vmx.c:3422`, `svm.c:1882`, which gate `rdmsr_safe()` strictly on `d->arch.msr_relaxed`), `read_msr()` lets any unprivileged PV64 guest with `trap_ctxt[X86_EXC_GP].address == 0` trigger physical `rdmsr_safe(reg, tmp)` on any host MSR (including MSRs explicitly denied by `guest_rdmsr()` such as `MSR_S_CET`, `MSR_PL0_SSP`, `MSR_X2APIC_*`, `MSR_RTIT_*`, `MSR_TEST_CTRL`, `MSR_PPIN`, `MSR_PKG_C*_RESIDENCY`, and arbitrary undocumented/platform MSRs).
- **shown (host MSR existence oracle):** If the physical MSR exists, `rdmsr_safe()` succeeds, Xen clears the pending `#GP` via `x86_emul_reset_event(ctxt)`, sets `*val = 0`, and resumes the guest cleanly (allowing silent repeated probing of host-present MSRs and logging `gprintk(XENLOG_WARNING, ...)` each time). If the MSR does not exist, `rdmsr_safe()` faults and Xen injects `#GP` with a zero handler address, crashing that guest domain (`create_bounce_frame`).
- **inferred (hardware side-effects / `#MC` / microarchitectural exposure):** `rdmsr_safe()` only catches `#GP` via `_ASM_EXTABLE`, not `#MC`, SMI triggers, read-side-effects, or long stalls on platform-specific/undocumented MSRs; it also loads host-secret MSR values (e.g., Xen's CET shadow stack pointer `MSR_PL0_SSP` or `MSR_PPIN`) into hardware registers and Xen's stack variable `tmp` on demand from an unprivileged guest.

### Preconditions under Qubes defaults
- Domain type: Any PV64 domain (in Qubes defaults, PV64 Linux stub domains of HVM qubes, or user-configured PV qubes).
- Privilege inside guest: PV64 guest kernel execution (required to call `HYPERVISOR_set_trap_table(NULL)` and execute `RDMSR` in `guest_kernel_mode`).
- Config / XSM: No special options required; works even when `msr_relaxed == false` (the Qubes/libxl default for created domains).
- Could not establish: Whether any specific physical MSR on Intel or AMD CPUs shipped with Qubes hardware causes a host `#MC`, hang, or cross-domain state corruption on read-only `rdmsr_safe()`.

### Decisive observation for a lab test
In a throwaway PV64 guest with `msr_relaxed=false`, call `HYPERVISOR_set_trap_table(NULL)` and execute `RDMSR` for an MSR explicitly rejected by `guest_rdmsr()` that exists on the host CPU (e.g., `MSR_S_CET` `0x6a2` or `MSR_IA32_FEATURE_CONTROL` `0x3a`). Observe that Xen logs `faking RDMSR 0x0000003a` on the hypervisor console and returns `RAX=0, RDX=0` without injecting `#GP` or crashing the guest, proving physical `rdmsr_safe()` executed despite `msr_relaxed == false` and `guest_rdmsr()` returning `X86EMUL_EXCEPTION`.

### Duplicate search
- Upstream `QubesOS/xen` `dev-qubes`: introduced in commit `6eef0a99262c` (Mar 12 2021, "x86/PV: conditionally avoid raising #GP for early guest MSR reads" for pre-4.14 Linux kernels); never removed or restricted.
- `xsa-history.tsv`: no XSA covers this fallback path.
- Tracker (`/srv/qubes-lab/tracker`): grep for `faking RDMSR` and `read_msr` returned no prior finding or submission covering this path.

### Comparison with r44
`r44` (`xen/arch/x86/pv/emul-priv-op.c:1047–1055`) has the **exact same code** (only `rdmsr_safe(reg, &tmp)` takes `&tmp` after the C `rdmsr_safe` rework).

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/emul-priv-op.c:read_msr` and `query --tree r43 "unprivileged guest rdmsr fallback executes physical rdmsr_safe when trap handler missing"` hits checked:
  - `write_msr` (`emul-priv-op.c:1052–1058, 1193`): returns immediately on `guest_wrmsr() != X86EMUL_UNHANDLEABLE` and only executes `rdmsr_safe` when `currd->arch.msr_relaxed` is true. Clean.
  - `vmx_msr_read_intercept` (`hvm/vmx/vmx.c:3422`) and `svm_msr_read_intercept` (`hvm/svm/svm.c:1882`): both execute fallback `rdmsr_safe()` strictly when `d->arch.msr_relaxed` is true. Clean.
  - `guest_rdmsr` (`xen/arch/x86/msr.c:43–318`): gates physical `rdmsr_safe()` to known allow-listed MSRs (or `is_hardware_domain`/`is_cpufreq_controller`). Clean.

### Feature / mode defaults under Qubes OS
- `msr_relaxed`: defaults to `false` on domain creation (`libxl_x86.c:825`), `true` only on restore/migration (`libxl_create.c:2430`). Guest cannot change it; this defect bypasses `msr_relaxed == false`.
- `trap_ctxt`: controllable by PV64 guest kernel via `HYPERVISOR_set_trap_table`.
- PV64 stub domains: default for all HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`).

### Ratings
- `defect: medium` — Allows an unprivileged PV64 guest to bypass both `msr_relaxed == false` and explicit `guest_rdmsr()` `#GP` rejections to execute physical `rdmsr_safe()` on arbitrary host MSRs (returning 0 and logging a warning).
- `trigger under Qubes defaults: low` — Requires PV64 guest-kernel control (e.g., stubdom kernel compromise), and without a hardware-specific read-side-effect/`#MC` MSR, the demonstrated impact is limited to host MSR presence probing and rate-limited guest log warnings.

---

## LEAD X43-0027-03 | xen/arch/x86/pv/emul-priv-op.c:193 | guest_io_okay() computes wrong #PF CR2 address (addr + bytes - rc instead of addr + 2 - rc)

### Path from attacker to the line
1. PV64 guest sets `v->arch.pv.iobmp` and `v->arch.pv.iobmp_nr > 0` via `PHYSDEVOP_set_iobitmap` (`xen/arch/x86/physdev.c:422–441`) with `iopl` insufficient (`!iopl_ok()`).
2. Guest executes a 1-byte or 4-byte I/O instruction (`inb`/`outb`/`inl`/`outl`/`insb`/`outsb`/`insl`/`outsl`) while the guest page containing `iobmp + (port >> 3)` (or the second byte at `+1`) is unmapped in the guest's kernel page tables.
3. `do_general_protection()` (`traps.c:1315`) -> `pv_emulate_privileged_op()` (`1366`) -> `read_io()` (`368`) / `write_io()` (`475`) / `rep_ins()` (`626`) / `rep_outs()` (`693`) -> `guest_io_okay()` (`emul-priv-op.c:161–195`).

### What the attacker controls and what goes wrong
`guest_io_okay()` always reads a fixed 2-byte `uint16_t mask` from `addr`, but computes the injected `#PF` faulting linear address (`CR2`) using the I/O port operand width `bytes` (`1`, `2`, or `4`) instead of `2` (`sizeof(mask)`):

```c
/* xen/arch/x86/pv/emul-priv-op.c:176-195 */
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

Consequences:
- **shown (wrong `#PF` CR2 injected into PV guest):** `__copy_from_guest_pv(&mask, addr, 2)` returns `rc` in `{1, 2}` (uncopied bytes out of 2).
  - For `bytes == 1` (`inb`/`outb`/`insb`/`outsb`): `(unsigned long)addr + 1 - rc` yields `addr - 1` when `rc == 2` (or `0xffffffffffffffff` if `addr == 0`), and `addr` when `rc == 1` (the mapped byte instead of the faulting byte `addr + 1`).
  - For `bytes == 4` (`inl`/`outl`/`insl`/`outsl`): `(unsigned long)addr + 4 - rc` yields `addr + 2` (`rc == 2`) or `addr + 3` (`rc == 1`), crossing into the following page when `addr` is at page offset `0xffe` or `0xfff`.
  - Only `bytes == 2` produces the correct faulting address `addr + 2 - rc`.
- **inferred (guest-local impact only):** Does not corrupt hypervisor state or cross domain boundaries; affects only the calling PV guest's own `#PF` handler (for example, a guest OS expecting accurate `CR2` on demand-paged or guard-page-adjacent I/O bitmap faults).

### Preconditions under Qubes defaults
- Domain type: PV64 domain with `v->arch.pv.iobmp_nr > 0`, `!iopl_ok()`, and an unmapped page at `iobmp + (port >> 3)` or `+ 1`.
- Config / XSM: None beyond `CONFIG_PV=y`.
- Guest-local functional bug; cannot escape a qube or crash the host.

### Decisive observation for a lab test
In a PV64 guest with `iopl == 0`, set `iobmp` to a page-aligned unmapped guest kernel address `A` with `nr_ports = 65536` via `PHYSDEVOP_set_iobitmap`, then execute `inb` (`bytes = 1`) on port 0. Observe the delivered `#PF` reports `CR2 = A - 1` (in the previous page) instead of `A`; for `inl` (`bytes = 4`) on port 0, observe `CR2 = A + 2` instead of `A`.

### Duplicate search
- Upstream `QubesOS/xen` `dev-qubes`: introduced in commit `8a6c495d7254` (Sep 30 2024, "x86/pv: Handle #PF correctly when reading the IO permission bitmap"); still unfixed in latest `dev-qubes`.
- `xsa-history.tsv`: no XSA covers this.
- Tracker (`/srv/qubes-lab/tracker`): grep for `guest_io_okay` returned no prior finding or submission.

### Comparison with r44
`r44` (`xen/arch/x86/pv/emul-priv-op.c:197`) has the **exact same bug** (`x86_emul_pagefault(0, (unsigned long)addr + bytes - rc, ctxt)`).

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/emul-priv-op.c:guest_io_okay`, `query --tree r43 "inject page fault with wrong cr2 address using wrong byte length minus copy remainder"`, and full grep of `x86_emul_pagefault(` across `xen/arch/x86/`:
  - `rep_ins` (`emul-priv-op.c:656–660`), `rep_outs` (`724–727`), `insn_fetch` (`1298–1305`), `emul-gate-op.c:141–148`, `ro-page-fault.c:54–58, 103–107`: all pass the matching copy size (`bytes_per_rep`, `bytes`, `sizeof(full)`). Clean.
  - `ioport_access_check` (`x86_emulate/x86_emulate.c:785`): passes fixed `2` into `read_ulong()`, which handles fault address internally. Clean.
  - Out-of-chunk note: `ptwr_emulated_read` (`xen/arch/x86/pv/ro-page-fault.c:40–43`) computes `addr + bytes - rc` when `!__addr_ok(addr)` short-circuits before `__copy_from_guest_pv` assigns `rc` (outside this chunk, noted for completeness).

### Feature / mode defaults under Qubes OS
- PV64 stub domains exist by default for HVM qubes; standard Linux `ioperm()` uses a mapped `io_bitmap` (`IO_BITMAP_BYTES + 1`), so this only triggers if a PV guest passes an unmapped or partially mapped `iobmp` to `PHYSDEVOP_set_iobitmap`.

### Ratings
- `defect: high` — Clear arithmetic bug (`bytes` used instead of `sizeof(mask)` / `2`) producing wrong `#PF` CR2 on every 1-byte or 4-byte I/O bitmap fault.
- `trigger under Qubes defaults: low` — Guest-local correctness bug only; no host crash, memory corruption, or cross-domain impact.

---

## LEAD X43-0027-04 | xen/arch/x86/pv/emul-priv-op.c:232 | Unlocked multiple reads (TOCTOU) of currd->arch.pci_cf8 across pci_cfg_ok() and pci_conf_read()/pci_conf_write() (dom0-only)

### Path from attacker to the line
1. Multi-vCPU PV hardware domain (`is_hardware_domain(currd)`) executes `outl` to port `0xcf8` on vCPU A concurrently with `in*`/`out*` to port `0xcfc..0xcff` on vCPU B.
2. `do_general_protection()` (`traps.c:1315`) -> `pv_emulate_privileged_op()` (`1366`) -> `read_io()`/`write_io()`/`rep_ins()`/`rep_outs()` -> `guest_io_read()` (`emul-priv-op.c:297–304`) or `guest_io_write()` (`438–445`) -> `pci_cfg_ok()` (`224–261`) -> `pci_conf_read()` (`303`) / `pci_conf_write()` (`444`).

### What the attacker controls and what goes wrong
`currd->arch.pci_cf8` is domain-wide state written without locking at `guest_io_write:436` (`currd->arch.pci_cf8 = data;`). On `0xcfc..0xcff` accesses, `pci_cfg_ok()` reads `currd->arch.pci_cf8` up to five separate times without snapshotting (`ACCESS_ONCE`), and returns `true` immediately when `!CF8_ENABLED(currd->arch.pci_cf8)` (bypassing `ro_map`, `xsm_pci_config_permission`, and `pci_conf_write_intercept`). Callers then re-read `currd->arch.pci_cf8` again when invoking `pci_conf_read()` or `pci_conf_write()`:

```c
/* xen/arch/x86/pv/emul-priv-op.c:224-261 */
static bool pci_cfg_ok(struct domain *currd, unsigned int start,
                       unsigned int size, uint32_t *write)
{
    uint32_t machine_bdf;

    if ( !is_hardware_domain(currd) )
        return false;

    if ( !CF8_ENABLED(currd->arch.pci_cf8) )
        return true;

    machine_bdf = CF8_BDF(currd->arch.pci_cf8);
    if ( write )
    {
        const unsigned long *ro_map = pci_get_ro_map(0);

        if ( ro_map && test_bit(machine_bdf, ro_map) )
            return false;
    }
    start |= CF8_ADDR_LO(currd->arch.pci_cf8);
    /* AMD extended configuration space access? */
    if ( CF8_ADDR_HI(currd->arch.pci_cf8) &&
...
/* xen/arch/x86/pv/emul-priv-op.c:302-303 and 443-444 */
            if ( pci_cfg_ok(currd, port & 3, size, NULL) )
                sub_data = pci_conf_read(currd->arch.pci_cf8, port & 3, size);
...
            if ( pci_cfg_ok(currd, port & 3, size, &data) )
                pci_conf_write(currd->arch.pci_cf8, port & 3, size, data);
```

Consequences:
- **shown (TOCTOU bypass of `pci_get_ro_map`, XSM, and `pci_conf_write_intercept`):** Racing vCPU A flipping `currd->arch.pci_cf8` between `0` (`!CF8_ENABLED`) and `0x80000000 | target_bdf | reg` while vCPU B executes `outl` to `0xcfc` allows `pci_cfg_ok()` to return `true` at line 233 while `pci_conf_write()` at line 444 writes directly to hardware PCI config space for `target_bdf`/`reg`, bypassing read-only device protection (`ro_map`), XSM (`xsm_pci_config_permission`), and MSI/MSI-X write interception (`pci_conf_write_intercept`).
- **shown (strictly restricted to hardware domain):** Line 229 (`if ( !is_hardware_domain(currd) ) return false;`) blocks all non-hardware PV domains (including all Qubes stub domains and unprivileged PV qubes).

### Preconditions under Qubes defaults
- Domain type: PV hardware domain (`is_hardware_domain(currd) == true`, multi-vCPU). Under Qubes OS defaults, `dom0` is the hardware domain and is trusted under the threat model (not an untrusted qube, stub domain, or driver domain).
- Only becomes a security boundary issue in disaggregated configurations where a PV hardware domain is untrusted relative to Xen or the control domain.

### Decisive observation for a lab test
In a multi-vCPU PV dom0, run one vCPU toggling `outl(0, 0xcf8)` and `outl(0x80000000 | bdf_in_ro_map | reg, 0xcf8)` while a second vCPU writes `0xcfc` targeting a PCI device marked read-only in `pci_get_ro_map(0)` or an MSI-X capability register; observe writes succeeding in hardware config space without `pci_conf_write_intercept()` running.

### Duplicate search
- Upstream `QubesOS/xen` `dev-qubes`: `git log -L :pci_cfg_ok:xen/arch/x86/pv/emul-priv-op.c` shows the unlocked multiple reads remain present through `f3a525c259` (Sep 2026).
- `xsa-history.tsv`: no XSA covers this.
- Tracker (`/srv/qubes-lab/tracker`): grep for `pci_cfg_ok` / `pci_cf8` returned no prior finding or submission.

### Comparison with r44
`r44` (`xen/arch/x86/pv/emul-priv-op.c:228–265, 307, 448`) has the **exact same TOCTOU pattern**.

### Variants
- `xenidx.py similar r43:xen/arch/x86/pv/emul-priv-op.c:pci_cfg_ok` and `query --tree r43 "read domain pci_cf8 multiple times without locking or ACCESS_ONCE snapshot across permission check and config access"` hits checked:
  - `vpci_portio_read` / `vpci_portio_write` (`xen/arch/x86/hvm/io.c:309, 340`): both snapshot `cf8 = ACCESS_ONCE(d->arch.hvm.pci_cf8)` once into a local variable before checking `CF8_ENABLED(cf8)` and decoding BDF/reg. Clean.
  - `arch_ioreq_server_get_type_addr` (`xen/arch/x86/hvm/ioreq.c:267`): copies `d->arch.hvm.pci_cf8` once into local `cf8` before checking `CF8_ENABLED(cf8)`. Clean.
  - `mmcfg_intercept_write` (`xen/arch/x86/mm.c:5257–5286`): uses per-fault `mmio_ctxt` fields (`seg`, `bdf`, `offset`), no shared mutable state. Clean.

### Feature / mode defaults under Qubes OS
- `dom0` is PV64 and is the sole hardware domain under Qubes OS 4.3 defaults (`is_hardware_domain(currd)` is true only for dom0). Guest domains cannot acquire `hardware_domain` status.

### Ratings
- `defect: medium` — Clear TOCTOU bug bypassing `pci_get_ro_map`, XSM, and MSI-X config write interception; fix is straightforward (snapshot `cf8 = ACCESS_ONCE(currd->arch.pci_cf8)` in callers and pass `cf8` into `pci_cfg_ok()`).
- `trigger under Qubes defaults: low` — Strictly gated by `is_hardware_domain(currd)` (dom0-only under Qubes OS defaults, which is trusted under the threat model).
