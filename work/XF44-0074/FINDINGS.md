# Findings: X44-0074

Chunk: `X44-0074` | tree `r44` | `xen/arch/x86/x86_emulate/decode.c:1000-1928` (`x86emul_decode`).

## LEAD X44-0074-01 | xen/arch/x86/x86_emulate/decode.c:1021 | Unvalidated ctxt->addr_size (0) and NULL ctxt->cpu_policy from pv_emulate_sw_interrupt() cause ring-0 NULL dereference (unapplied XSA-551)

- **Path from attacker to the line**:
  1. PV64 guest (in Qubes OS defaults: any HVM qube's Linux PV64 stub domain, e.g. `sys-net-dm` or `sys-usb-dm`) executes `INT $N` (for any vector `N` other than `3`, `4`, `0x80`, `0x82`, or `0x80` with `trap_ctxt[0x80].eip == 0`) where Xen's IDT has `DPL == 0`, raising `#GP` with `error_code = (N << 3) | X86_XEC_IDT`.
  2. `do_general_protection()` (`xen/arch/x86/traps.c:1441-1451`) checks `regs->error_code & X86_XEC_IDT` and `permit_softint(TI_GET_DPL(ti), v, regs)` (`xen/arch/x86/include/asm/regs.h:18-19`), then calls `pv_emulate_sw_interrupt(regs)` (`traps.c:1449`).
  3. `pv_emulate_sw_interrupt()` (`xen/arch/x86/pv/emul-priv-op.c:1441-1460`) zero-initializes `struct priv_op_ctxt ctxt` with only `.ctxt.regs = regs` and `.ctxt.lma = !is_pv_32bit_domain(currd)` (leaving `ctxt.ctxt.addr_size == 0` and `ctxt.ctxt.cpu_policy == NULL`), calls `pv_emul_read_descriptor(regs->cs, curr, &ctxt.cs.base, &ctxt.cs.limit, &ar, 1)` (`xen/arch/x86/pv/emulate.c:68-72`, which sets `base = 0UL`, `limit = ~0UL` for 64-bit CS with `_SEGMENT_L`), and calls `x86_decode_insn(&ctxt.ctxt, insn_fetch)` (`emul-priv-op.c:1460`).
  4. `x86_decode_insn()` (`xen/arch/x86/x86_emulate/decode.c:38`) calls `x86emul_decode(s, ctxt, &ops)` (`decode.c:1003`).
  5. `x86emul_decode()` (`decode.c:1021-1022`) computes `s->op_bytes = def_op_bytes = ad_bytes = def_ad_bytes = ctxt->addr_size / 8;` (`= 0`) without validating `ctxt->addr_size` or `ctxt->cpu_policy`.
  6. `insn_fetch_type(uint8_t)` (`decode.c:1034`) calls `insn_fetch()` (`emul-priv-op.c:1320`) -> `pv_emul_virt_to_linear()` (`emul-priv-op.c:599-603`), which sees `ctxt->addr_size < 64` and `offset <= ~0UL`, truncating `*addr = (uint32_t)*addr`.
  7. `x86emul_decode()` then either hits `default: ASSERT_UNREACHABLE();` (`decode.c:1123`) on VEX/XOP/EVEX bytes (`r43` has `BUG()` at `decode.c:1122`), or calls `decode_twobyte()` (`decode.c:1791`) -> `vcpu_has_cr8_legacy()` (`decode.c:783`, `private.h:572`) on `0xf0 0x0f 0x20/0x22`, dereferencing `ctxt->cpuid` (`NULL`).

- **What the attacker controls and what goes wrong**:
  - Guest controls `RIP` (placed at `>= 4 GiB`, e.g. `0x1_0010_0000`, containing `INT $N`), the guest memory mapped at `(uint32_t)RIP` (`0x0010_0000`, containing `0xf0 0x0f 0x20 0xc0` or a VEX/XOP/EVEX prefix `0xc4`/`0xc5`/`0x62`/`0x8f 0xc8`), and `v->arch.pv.trap_ctxt[N]` DPL via `HYPERVISOR_set_trap_table` (`xen/arch/x86/pv/callback.c:340`).
  - Quoted code (`xen/arch/x86/pv/emul-priv-op.c:1441-1461` and `xen/arch/x86/pv/emul-priv-op.c:597-604`):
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
        state = x86_decode_insn(&ctxt.ctxt, insn_fetch);
    ```
    ```c
        *addr = base + offset;

        if ( ctxt->addr_size < 64 )
        {
            if ( limit < bytes - 1 || offset > limit - bytes + 1 )
                rc = X86EMUL_EXCEPTION;
            *addr = (uint32_t)*addr;
        }
    ```
  - Quoted code (`xen/arch/x86/x86_emulate/decode.c:1021-1022, 1118-1124, 1790-1792` and `decode.c:782-787`):
    ```c
        s->op_bytes = def_op_bytes = ad_bytes = def_ad_bytes =
            ctxt->addr_size / 8;
    ```
    ```c
            if ( !s->ext && ((b & ~1) == 0xc4 || (b == 0x8f && (s->modrm & 0x18)) ||
                             b == 0x62) )
                switch ( def_ad_bytes )
                {
                default:
                    ASSERT_UNREACHABLE(); /* Shouldn't be possible. */
                    return X86EMUL_UNHANDLEABLE;
    ```
    ```c
        case 0x20: case 0x22: /* mov to/from cr */
            if ( s->lock_prefix && vcpu_has_cr8_legacy() )
    ```
  - Consequences:
    - (`shown`) Deterministic single-vCPU address truncation: executing `INT $N` at `RIP >= 4 GiB` fetches instruction bytes from `(uint32_t)RIP` instead of `RIP`, requiring no concurrent vCPU race.
    - (`shown`) Ring-0 NULL pointer dereference in `decode_twobyte()` (`decode.c:783`) via `x86emul_decode()` (`decode.c:1791`) on `0xf0 0x0f 0x20/0x22`: dereferences `ctxt->cpuid->extd.cr8_legacy` with `ctxt->cpuid == NULL`, causing an immediate Xen hypervisor `#PF` / host panic on SMAP-enabled hosts (or reading guest/unmapped address near 0 without SMAP).
    - (`shown`) `ASSERT_UNREACHABLE()` hit at `decode.c:1123` on VEX/XOP/EVEX bytes (`r44` debug build panic; in `r43` `decode.c:1122` this is a release-build `BUG()`, causing immediate host panic regardless of SMAP).
    - (`shown`) Broken 64-bit `INT $N` decoding (`mode_64bit()` is false): REX prefixes (`0x40..0x4f`) are treated as 1-byte opcodes, `0x66`/`0x67` produce invalid size `6`, and `SrcImm` fetch at `decode.c:1769` fetches 0 bytes.

- **Preconditions under Qubes defaults**:
  - Domain type: PV64 domain. Under Qubes OS defaults, AppVMs are PVH, while every HVM qube (`sys-net`, `sys-usb`, etc.) runs a PV64 Linux stub domain (`*-dm`) with `CONFIG_PV=y`.
  - Attacker privilege inside the PV64 stub domain: guest kernel control (e.g. compromised stubdom kernel or root capable of installing a `trap_ctxt[N]` entry via `HYPERVISOR_set_trap_table` or executing `INT $N` in kernel mode on an existing `DPL >= 1` vector); unprivileged ring-3 code inside a PV64 guest can only trigger this if the guest kernel has already registered a `DPL == 3` non-fastpath vector (not established for stock Qubes Linux stubdom initramfs; `unknown` whether any non-`0x80` `DPL == 3` vector exists in the stubdom Linux kernel).
  - Host CPU / config: IDT delivery mode (`opt_fred == 0`, default on current Intel/AMD hosts; `CONFIG_DEBUG` off; XSM off). For the NULL dereference to panic Xen, host SMAP must be active (or guest page 0 unmapped in Xen's view); in `r43` the `BUG()` at `decode.c:1122` panics unconditionally even without SMAP.
  - Note: `pv_emulate_gate_op()` (`xen/arch/x86/pv/emul-gate-op.c:167`) has the same NULL `cpu_policy` defect for PV32, which is unreachable under Qubes defaults because `CONFIG_PV32` is not set.

- **Decisive observation for a lab test**:
  - In a single-vCPU PV64 guest on `r44` (or `r43`) with SMAP enabled, map `INT $N` at a virtual address `>= 4 GiB` with `trap_ctxt[N]` permitted by `permit_softint()` and place the bytes `0xf0 0x0f 0x20 0xc0` at `(uint32_t)RIP`; on `r44`/`r43` without XSA-551, the hypervisor crashes immediately with a ring-0 `#PF` faulting near `0x0000000000000000` inside `x86emul_decode`/`decode_twobyte` (or on `r43`, placing `0xc4` triggers `Xen BUG at arch/x86/x86_emulate/decode.c:1122`). After applying XSA-551, Xen reads `INT $N` from the full 64-bit `RIP` and cleanly injects the guest software interrupt without crashing.

- **Duplicate search**:
  - **Known published advisory**: **XSA-551 / CVE-2026-142568** (`x86/pv: NULL cpu_policy pointer dereference during emulation`, published 2026-12-11, upstream fix `59d66861d599` / `2bd1a40c2a34`, stable-4.19 `43da705865`).
  - `xsa-history.tsv`: lists `xen/arch/x86/x86_emulate/decode.c` -> `XSA-551:2bd1a40c2a34(+5)`.
  - Upstream repo on `aws` (`/srv/qubes-lab/repos/xen`, `dev-qubes` `HEAD` `119f9b8f47`): `pv_emulate_sw_interrupt()` (`emul-priv-op.c:1442-1478`) and `pv_emulate_gate_op()` (`emul-gate-op.c:163-205`) still do **not** have XSA-551 applied; introduced by `a934a600c454` (`x86/pv: Don't assume that INT $imm8 instructions are two bytes long`).
  - Tracker grep (`/srv/qubes-lab/tracker`): already tracked as `#11327` `11327-05` (`11327-05-xen-419-pv-sw-interrupt-addr-size.patch`) and `work/E-lab-freshness/xsa/xsa551-4.20.patch` / `advisory-551.txt`, and noted as absent in Qubes `4.19.6-7` (and confirmed still absent in `r43` 4.19.6-9 and `r44` 4.22.0-1).

- **Comparison with `r43`**:
  - `r43` (`xen/arch/x86/pv/emul-priv-op.c:1417-1460`) has the exact same uninitialized `ctxt.ctxt.addr_size` and `ctxt.ctxt.cpu_policy`. Additionally, `r43` (`xen/arch/x86/x86_emulate/decode.c:1122`) has a hard `BUG()` instead of `ASSERT_UNREACHABLE()` on `def_ad_bytes == 0`, so `r43` crashes in release builds on both `0xf0 0x0f 0x20/0x22` (NULL deref) and `0xc4`/`0xc5`/`0x62`/`0x8f 0xc8` (`BUG()`).

- **Variants (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:x86emul_decode -k 15` returned `decode_twobyte`, `decode_0f38`, `x86_emulate`, `decode_onebyte`, `decode_0f3a`, `x86_decode_insn`, `decode_disp8scale`, `x86emul_0fae`, `decode_vmx_inst`, `x86emul_fpu`, `x86_insn_is_mem_write`, `x86emul_0f01`, `_decode_gpr`, `x86_emul_rmw`.
  - `xenidx.py query --tree r44 'caller initializes x86_emulate_ctxt without setting addr_size or cpu_policy before x86_decode_insn' -k 15` returned `x86_decode_insn`, `x86_emulate`, `hvm_emulate_init_per_insn`, `x86emul_decode`, `hvm_emulate_one_insn`, `x86_emulate_wrapper`, `init_context`, `_hvm_emulate_one`, `decode_twobyte`, `decode_onebyte`, `x86_insn_length`, `decode_vmx_inst`, `hvm_emulate_init_once`, `decode_0f38`, `insn_fetch`.
  - Audited every caller of `x86_decode_insn()` and `x86_emulate()` across `r44`:
    - `pv_emulate_gate_op()` (`emul-gate-op.c:167`): same missing `cpu_policy` (PV32-only; fixed by XSA-551).
    - `pv_emulate_privileged_op()` (`emul-priv-op.c:1371,1391`): sets both `cpu_policy` and `addr_size` (XSA-551 additionally rejects `lma && L && DB`).
    - `pv_ro_page_fault()` (`ro-page-fault.c:418-431`): sets both `cpu_policy` and `addr_size` (XSA-551 fixes it to read CS descriptor instead of assuming 64).
    - `hvm_emulate_init_once()` + `hvm_emulate_init_per_insn()` (`hvm/emulate.c:2928-2970`): sets both `cpu_policy` and `addr_size` in `{16, 32, 64}`.
    - `shadow_init_emulation()` (`mm/shadow/hvm.c:310-338`, not built): sets both `cpu_policy` and `addr_size` in `{16, 32, 64}`.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_PV=y`: enabled in `r44/xen/.config` (and `r43/xen/.config`); guest cannot change.
  - PV64 Linux stub domains: enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196-197` (`vm.features.check_with_template('linux-stubdom', True)` -> `type="stubdom-linux"`) and `tools/libs/light/libxl_dm.c:2143` (spawns PV stubdom); guest cannot change.
  - `opt_fred` (`fred=` Xen command line): defaults to `0` on Intel and on any CPU lacking hardware FRED (`xen/arch/x86/traps-setup.c:389-395`; not overridden in Qubes boot config); guest cannot change.
  - `CONFIG_PV32`: unset in `r44/xen/.config` (excludes the `pv_emulate_gate_op` variant under Qubes defaults).
  - `CONFIG_DEBUG`: unset in `r44/xen/.config` (so `r44` `ASSERT_UNREACHABLE()` compiles out, while the NULL dereference in `r44` and `BUG()` in `r43` remain active in release builds).

- **Ratings**:
  - `defect: high` — deterministic ring-0 NULL pointer dereference in Xen (`r44` and `r43`) plus release-build `BUG()` in `r43`, crashing the whole host (confirmed by XSA-551, unapplied in both Qubes trees).
  - `trigger under Qubes defaults: high` — unapplied in both `r44` (4.22.0-1) and `r43` (4.19.6-9); reachable on a single vCPU without any race by a compromised PV64 stub domain under default Qubes OS settings.

---

## LEAD X44-0074-02 | xen/arch/x86/x86_emulate/decode.c:1136 | Missing s->lock_prefix check on VEX/XOP/EVEX prefixes allows LOCK CMPccXADD and premature SrcMem reads before #UD

- **Path from attacker to the line**:
  1. An HVM or PVH qube triggers instruction emulation (e.g. MMIO/EPT violation -> `hvm_hap_nested_page_fault()` -> `hvm_emulate_one_mmio()` -> `hvm_emulate_one()` -> `_hvm_emulate_one()` at `xen/arch/x86/hvm/emulate.c:2759`).
  2. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1288`) calls `x86emul_decode(&state, ctxt, ops)` (`decode.c:1003`).
  3. In the prefix loop, `0xf0` sets `s->lock_prefix = true` (`decode.c:1057-1059`).
  4. On a subsequent VEX (`0xc4`/`0xc5`), XOP (`0x8f` with `modrm & 0x18`), or EVEX (`0x62`) prefix byte, `x86emul_decode()` enters `case 8:` (`decode.c:1134-1136`) and executes `generate_exception_if(s->rex_prefix || s->vex.pfx, X86_EXC_UD);` without checking `s->lock_prefix`.
  5. `x86emul_decode()` returns `X86EMUL_OKAY` with `s->lock_prefix == true` to `x86_emulate()`, which then executes `SrcMem` memory reads at `x86_emulate.c:1352-1365` (before `switch ( d & DstMask )` at `x86_emulate.c:1426`) or dispatches `CMPccXADD` at `x86_emulate.c:6830-6837` -> `x86_emul_rmw()` (`x86_emulate.c:8485-8516`).

- **What the attacker controls and what goes wrong**:
  - Guest supplies a `0xf0` (`LOCK`) prefix immediately before a VEX, XOP, or EVEX instruction targeting MMIO or unmapped memory.
  - Quoted code (`xen/arch/x86/x86_emulate/decode.c:1057-1059, 1134-1136`):
    ```c
        case 0xf0: /* LOCK */
            s->lock_prefix = true;
            break;
    ```
    ```c
            case 8:
                /* VEX / XOP / EVEX */
                generate_exception_if(s->rex_prefix || s->vex.pfx, X86_EXC_UD);
    ```
  - Quoted consumer code (`xen/arch/x86/x86_emulate/x86_emulate.c:1351-1365, 1491-1525, 6830-6837`):
    ```c
    case SrcMem:
        if ( state->simd_size != simd_none )
            break;
        ea.bytes = (d & ByteOp) ? 1 : op_bytes;
    srcmem_common:
        src = ea;
        ...
        else if ( (rc = read_ulong(src.mem.seg, src.mem.off,
                                   &src.val, src.bytes, ctxt, ops)) )
            goto done;
        break;
    ```
    ```c
    case DstMem:
        ...
        else if ( d & Mov )
        {
            generate_exception_if(lock_prefix, X86_EXC_UD);
            fail_if(!ops->write);
        }
        else if ( !ops->rmw )
        {
            fail_if(lock_prefix ? !ops->cmpxchg : !ops->write);
            ...
        }
        break;
    ```
    ```c
    case X86EMUL_OPC_VEX_66(0x0f38, 0xe0) ...
         X86EMUL_OPC_VEX_66(0x0f38, 0xef): /* cmp<cc>xadd r,r,m */
        generate_exception_if(!mode_64bit() || dst.type != OP_MEM || vex.l,
                              X86_EXC_UD);
        host_and_vcpu_must_have(cmpccxadd);
        fail_if(!ops->rmw);
        state->rmw = rmw_cmpccxadd;
        break;
    ```
  - Consequences:
    - (`shown`) Violates Intel SDM Vol. 2A (2.3.5, 2.6.1) and AMD APM Vol. 3 (XOP), which require `#UD` whenever `LOCK` (`0xf0`) precedes any VEX, EVEX, or XOP prefix.
    - (`shown`) For `LOCK` + VEX `SrcMem` instructions with `simd_size == simd_none` (BMI1/BMI2 `andn`, `bzhi`, `bextr`, `pext`, `pdep`, `mulx`, `shlx`, `sarx`, `shrx`, `rorx`, `Grp17`, and `vldmxcsr`), `x86_emulate.c:1363` executes `read_ulong()` before `case DstReg:` (`x86_emulate.c:1438`) or `case DstImplicit:` (`x86_emulate.c:1430`) raises `#UD`, producing spurious MMIO reads or `#PF` instead of `#UD`.
    - (`shown`) For `LOCK CMPccXADD` (`0xf0` + `VEX.66.0F38.E0..EF` with `OP_MEM`), `ext0f38_table[0xe0..0xef]` (`decode.c:447`) sets `to_mem = 1`, `simd_size = simd_none`, and no `Mov` flag; because HVM supplies `ops->rmw = hvmemul_rmw`, neither `case DstMem:` (`x86_emulate.c:1491-1525`) nor `case X86EMUL_OPC_VEX_66(0x0f38, 0xe0..0xef):` (`x86_emulate.c:6830-6837`) nor `rmw_cmpccxadd` (`x86_emulate.c:8485-8516`) checks `lock_prefix`, so `LOCK CMPccXADD` succeeds instead of raising `#UD`.
    - (`shown`) Does not crash Xen, corrupt hypervisor memory, or cross domain isolation boundaries.

- **Preconditions under Qubes defaults**:
  - Any HVM or PVH qube (`CONFIG_HVM=y`, XSM off) executing an emulated instruction (e.g. MMIO operand) on a CPU exposing BMI1/BMI2 (for premature `SrcMem` read before `#UD`), or on a CPU with `CMPccXADD` explicitly opted into the domain CPUID policy (for `LOCK CMPccXADD` completing without `#UD`).
  - No missing unknowns on code path.

- **Decisive observation for a lab test**:
  - In an HVM or PVH guest on Haswell+/Zen+ hardware, execute `LOCK ANDN` (`0xf0 0xc4 0xe2 0x78 0xf2 0x00`) with `%rax` pointing to an MMIO device register whose read has an observable side effect (or a page triggering MMIO emulation followed by a second-page fault) and observe the MMIO read occurring (or `#PF` being delivered) prior to `#UD`. On a host with `CMPccXADD` opted in, execute `LOCK CMPNZADD` (`0xf0 0xc4 0xe2 0x79 0xe5 ...`) against an MMIO address and observe completion (`X86EMUL_OKAY`) instead of `#UD`.

- **Duplicate search**:
  - Upstream repo on `aws` (`/srv/qubes-lab/repos/xen`, `dev-qubes` `HEAD` `119f9b8f47`): still present identically at `xen/arch/x86/x86_emulate/decode.c:1156` (`generate_exception_if(s->rex_prefix || s->vex.pfx, X86_EXC_UD);`).
  - `xsa-history.tsv`: no XSA covers `lock_prefix` on VEX/XOP/EVEX.
  - Tracker grep (`/srv/qubes-lab/tracker`) and `JUDGE-QUEUE`: no matching finding or queue item.

- **Comparison with `r43`**:
  - `r43` (`xen/arch/x86/x86_emulate/decode.c:1134`) has the exact same missing `s->lock_prefix` check (triggering the BMI1/BMI2 premature `SrcMem` read before `#UD`). `CMPccXADD` support was added in `r44` (commit `3d65f1c072`), so the `LOCK CMPccXADD` completion consequence applies to `r44` (Xen 4.22+) and upstream `HEAD`.

- **Variants (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:x86emul_decode -k 15` and `xenidx.py query --tree r44 'x86 instruction decoder VEX EVEX prefix validation lock prefix UD exception' -k 15` returned `x86emul_decode`, `x86_emulate`, `decode_0f3a`, `decode_twobyte`, `hvm_ud_intercept`, `validate`, `decode_vex_gpr`, `decode_0f38`, `decode_vmx_inst`, `nvmx_intercepts_exception`, `x86emul_0f01`.
  - Checked all `lock_prefix` sites in `xen/arch/x86/x86_emulate/` (`decode.c` and `x86_emulate.c`): `decode_twobyte()` checks `lock_prefix` on `0x20..0x23` (`decode.c:791`); `x86_emulate.c` rejects `lock_prefix` on `DstImplicit` (when `vex.opcx != 0`, line 1430), `DstReg` (line 1438), `DstMem` with `simd_size != simd_none` (line 1494), `DstMem` with `OP_REG` (line 1501), and `DstMem` with `Mov` (line 1513). Among VEX/XOP/EVEX `DstMem` opcodes, `ext0f3a_table[0x14..0x17]`, `ext0f38_table[0xf1]`, and `twobyte_table[0x7e]` all set `Mov`/`TwoOp`; only `CMPccXADD` (`ext0f38_table[0xe0..0xef]`) lacks `Mov` and bypasses all `lock_prefix` checks.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.
  - `BMI1` / `BMI2`: marked `/*A` (available by default to all guests on capable hardware) in `xen/include/public/arch-x86/cpufeatureset.h:191,196`; not masked off in `qubes-core-admin/templates/libvirt/xen.xml`; guest cannot enable if host CPU lacks them.
  - `CMPCCXADD`: marked `/*a` (opt-in only, disabled by default) in `xen/include/public/arch-x86/cpufeatureset.h:308`; not enabled in `qubes-core-admin/templates/libvirt/xen.xml`; guest cannot enable it itself.

- **Ratings**:
  - `defect: medium` — unambiguous x86 architectural emulation bug in `decode.c:1136` (allows `LOCK CMPccXADD` and performs `SrcMem`/MMIO reads before `#UD` on `LOCK` + VEX/XOP/EVEX), with no Xen host crash or cross-domain impact.
  - `trigger under Qubes defaults: high` — any HVM or PVH qube on Haswell+/Zen+ hardware reaches the `LOCK` + BMI1/BMI2 `SrcMem`-before-`#UD` path on MMIO; the `LOCK CMPccXADD` sub-case is `low` because `CMPCCXADD` is opt-in (`/*a`).

---

## LEAD X44-0074-03 | xen/arch/x86/x86_emulate/decode.c:1185 | Non-64-bit EVEX decoding preserves s->evex.RX=0 and copy_EVEX() omits RX masking, causing 64-bit host stubs to read ZMM16-ZMM23 for 32-bit guests

- **Path from attacker to the line**:
  1. A 32-bit HVM or PVH guest (or a 32-bit compatibility-mode task inside a 64-bit HVM/PVH guest) with AVX-512 enabled in `XCR0` executes a 3-operand EVEX instruction accessing MMIO with `EVEX.V' == 0` (`s->evex.RX == 0`), e.g. `VADDPS xmm0, xmm0, [eax]` encoded as `62 F1 7C 00 58 00`.
  2. `hvm_hap_nested_page_fault()` -> `hvm_emulate_one_mmio()` -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`x86_emulate.c:1288`) -> `x86emul_decode()` (`decode.c:1003`).
  3. `x86emul_decode()` enters `case 4:` -> `case 8:` (`decode.c:1130-1189`): forces `s->vex.b = 1` (`decode.c:1172`) and `s->evex.R = 1` (`decode.c:1185-1186`) when `!mode_64bit()`, while leaving `s->evex.RX` as `0`.
  4. In `x86_emulate()`, 3-operand EVEX instructions (not `TwoOp`) skip the `!evex.RX` `#UD` check at `x86_emulate.c:8166`, call `copy_EVEX(opc, evex)` (`x86_emulate.c:99-106, 8174`), which masks `(evex).reg |= 8` when `!mode_64bit()` but leaves `evex.RX == 0`, and execute the stub in 64-bit Xen host mode via `invoke_stub()` (`x86_emulate.c:8297`).

- **What the attacker controls and what goes wrong**:
  - Guest supplies an EVEX-encoded 3-operand instruction in 32-bit protected/compatibility mode (`!mode_64bit()`) with payload byte P2 bit 3 (`EVEX.V'`, `s->evex.RX`) cleared to `0`.
  - Quoted code (`xen/arch/x86/x86_emulate/decode.c:1168-1189` and `xen/arch/x86/x86_emulate/x86_emulate.c:99-106`):
    ```c
                    else
                    {
                        /* Operand size fixed at 4 (no override via W bit). */
                        s->op_bytes = 4;
                        s->vex.b = 1;
                    }
                    switch ( b )
                    {
                    case 0x62:
                        opcode = X86EMUL_OPC_EVEX_;
                        s->evex.raw[0] = s->vex.raw[0];
                        s->evex.raw[1] = s->vex.raw[1];
                        s->evex.raw[2] = insn_fetch_type(uint8_t);

                        generate_exception_if(!s->evex.mbs || s->evex.mbz, X86_EXC_UD);
                        generate_exception_if(!s->evex.opmsk && s->evex.z, X86_EXC_UD);

                        if ( !mode_64bit() )
                            s->evex.R = 1;

                        s->vex.opcx = s->evex.opcx;
                        break;
    ```
    ```c
    #define copy_EVEX(ptr, evex) ({ \
        if ( !mode_64bit() ) \
            (evex).reg |= 8; \
        (ptr)[1 - EVEX_PFX_BYTES] = (evex).raw[0]; \
        (ptr)[2 - EVEX_PFX_BYTES] = (evex).raw[1]; \
        (ptr)[3 - EVEX_PFX_BYTES] = (evex).raw[2]; \
        container_of((ptr) + 1 - EVEX_PFX_BYTES, typeof(evex), raw[0]); \
    })
    ```
  - Consequences:
    - (`shown`) Commit `5d91b689dde4` deliberately stopped rejecting `!evex.RX` in `decode.c` for non-64-bit mode because hardware only requires `EVEX.V' == 1` when `V'` does not encode a register (`TwoOp`, checked at `x86_emulate.c:8166`), and ignores `EVEX.V'` (like `EVEX.vvvv[3]`) on 3-operand instructions in 32-bit mode. However, because `decode.c:1185-1186` preserves `s->evex.RX == 0` and `copy_EVEX()` (`x86_emulate.c:100-101`) only sets `(evex).reg |= 8` without setting `(evex).RX = 1`, the 64-bit stub emitted by Xen executes with `EVEX.V' == 0` and reads `ZMM16..ZMM23` instead of `ZMM0..ZMM7`.
    - (`shown`) Even in `vfmaddcph`/`vfcmaddcph`/`vfmulcph`/`vfcmulcph` (`x86_emulate.c:7877-7880`), `src1` explicitly ignores `evex.RX` in 32-bit mode (`else src1 &= 7;`) for the destination-overlap check, yet `copy_EVEX()` still passes `evex.RX == 0` into the 64-bit stub, reading `ZMM16..ZMM23`.
    - (`shown`) No cross-domain register leak occurs: `vcpu_restore_fpu()` (`xen/arch/x86/i387.c:180`) runs `fpu_xrstor(v, XSTATE_ALL)`, so `ZMM16..ZMM31` belong to the current vCPU's own XSAVE state; the defect is guest-visible wrong emulation result / exposure of the guest vCPU's own `ZMM16..ZMM23` to 32-bit mode.

- **Preconditions under Qubes defaults**:
  - HVM or PVH qube (`CONFIG_HVM=y`, XSM off) on an AVX-512-capable host CPU (e.g. Intel Ice Lake/Tiger Lake/Sapphire Rapids or AMD Zen 4/Zen 5).
  - Guest enables AVX-512 in `XCR0` (`OPMASK | ZMM | HI_ZMM`), runs in 32-bit protected or compatibility mode (`!mode_64bit()`), and triggers emulation (MMIO) on a 3-operand EVEX instruction with `EVEX.V' == 0`.

- **Decisive observation for a lab test**:
  - On an AVX-512 host, load distinct values into `ZMM0` and `ZMM16` in a 64-bit HVM/PVH guest vCPU, switch to 32-bit compatibility mode, and execute an MMIO-emulated `VADDPS xmm1, xmm0, [eax]` encoded with `EVEX.V' == 0` (`62 F1 7C 00 58 08`); observe `xmm1` receiving `xmm16 + [eax]` instead of `xmm0 + [eax]` (whereas native 32-bit execution on RAM produces `xmm0 + [eax]`, or `#UD` if hardware enforces `V' == 1`).

- **Duplicate search**:
  - Upstream repo on `aws` (`/srv/qubes-lab/repos/xen`, `dev-qubes` `HEAD` `119f9b8f47`): still present identically at `decode.c:1205-1206` and `x86_emulate.c:149-156`. Commit `5d91b689dde4` (2018-10-26) removed `generate_exception_if(!evex.RX, EXC_UD)` from `decode.c` without adding `(evex).RX = 1` to `copy_EVEX()`.
  - `xsa-history.tsv`: no XSA covers `EVEX.RX` / `copy_EVEX`.
  - Tracker grep (`/srv/qubes-lab/tracker`) and `JUDGE-QUEUE`: no matching finding or queue item.

- **Comparison with `r43`**:
  - `r43` has identical code at `xen/arch/x86/x86_emulate/decode.c:1183-1184` and `xen/arch/x86/x86_emulate/x86_emulate.c:99-106`.

- **Variants (`xenidx.py`)**:
  - `xenidx.py similar r44:xen/arch/x86/x86_emulate/decode.c:x86emul_decode -k 15` and `xenidx.py query --tree r44 'EVEX prefix 32-bit mode register bit masking copy_EVEX' -k 10` returned `x86_emulate`, `decode_0f3a`, `mkec`, `x86emul_decode`, `guest_efer`, `pv_emulate_privileged_op`, `cpuid_ecx`, `hpet_fixup_reg`, `fold_pse36`.
  - Checked all other EVEX 32-bit bit-masking sites in `x86_emulate/`: `decode.c:1172` masks `vex.b = 1`; `decode.c:1186` masks `evex.R = 1`; `decode.c:1689-1690` guards `vSIB` `evex.RX` with `mode_64bit()`; `x86_emulate.c:6554` explicitly sets `pevex->RX = 1` on the gather writeback stub; `copy_VEX()` (`x86_emulate.c:68-69`) masks `vex.reg |= 8`; only `copy_EVEX()` (`x86_emulate.c:100-101`) misses `(evex).RX = 1` when `!mode_64bit()`.

- **Optional features / modes / Qubes defaults**:
  - `CONFIG_HVM=y`: enabled in `r44/xen/.config`; guest cannot change.
  - `AVX512F` / `AVX512VL` / `AVX512DQ` / `AVX512BW` / `AVX512_FP16`: marked `/*A` (available by default to all guests when host CPU supports them) in `xen/include/public/arch-x86/cpufeatureset.h:204-291`; not masked off in `qubes-core-admin/templates/libvirt/xen.xml`; guest enables in `XCR0` via `XSETBV`.

- **Ratings**:
  - `defect: medium` — clear 32-bit EVEX emulation correctness defect across `decode.c:1185` and `copy_EVEX()` (`x86_emulate.c:100-101`), causing 64-bit host stubs to read `ZMM16..ZMM23` instead of `ZMM0..ZMM7`; no host crash or cross-domain leak.
  - `trigger under Qubes defaults: medium` — requires an AVX-512 host CPU plus a 32-bit HVM/PVH guest (or 32-bit compat task) triggering MMIO emulation on a 3-operand EVEX instruction with `EVEX.V' == 0`.
