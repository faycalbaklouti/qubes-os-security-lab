# Findings: Chunk X44-0079

## LEAD X44-0079-01 | xen/arch/x86/x86_emulate/x86_emulate.c:8615 | rmw_cmpccxadd stub-failure path skips put_stub() and triggers Ring-0 NULL dereference in x86_emulate()

### Path from attacker to the line

1. HVM or PVH guest triggers instruction emulation (for example via an EPT/NPT violation on MMIO, a `p2m_ram_logdirty` page, or a multi-vCPU RIP overwrite racing an MMIO exit): `hvm_emulate_one_mmio()` (`xen/arch/x86/include/asm/hvm/emulate.h:92`) -> `hvm_emulate_one_insn()` (`xen/arch/x86/hvm/io.c:60`) -> `hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2833`) -> `_hvm_emulate_one(..., &hvm_emulate_ops, ...)` (`xen/arch/x86/hvm/emulate.c:2731`).
2. `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1256`) zero-initializes its own local `struct x86_emulate_stub stub = {};` (`x86_emulate.c:1275`, so `stub.func == NULL`), decodes a 64-bit `VEX.128.66.0F38.W{0,1} E0..EF /r` (`CMP<cc>XADD`) instruction with a memory operand (`decode.c:938-950,1155-1276`), checks `!mode_64bit() || dst.type != OP_MEM || vex.l` and `host_and_vcpu_must_have(cmpccxadd)` (`x86_emulate.c:6830-6837`), and sets `state->rmw = rmw_cmpccxadd`. Because it is VEX-encoded (`evex.opmsk == 0`), `x86_emulate()` never calls `get_stub(stub)`.
3. `x86_emulate()` sets `state->stub_exn = &stub_exn` and calls `ops->rmw(...)` (`x86_emulate.c:8128-8134`) -> `hvmemul_rmw()` (`xen/arch/x86/hvm/emulate.c:1523`).
4. `hvmemul_rmw()` maps the target address (or uses `&data` for MMIO/`known_gla`) and calls `x86_emul_rmw()` (`xen/arch/x86/hvm/emulate.c:1557` or `1568`).
5. `x86_emul_rmw()` enters `case rmw_cmpccxadd:` (`x86_emulate.c:8488`), allocates a *separate* block-local `struct x86_emulate_stub stub = {};` (`8490`), calls `get_stub(stub)` (`8491`), emits the 5-byte `CMP<cc>XADD` stub + `place_ret(&buf[5])` (`8496-8503`), and invokes it via `invoke_stub()` (`8506-8511`).
6. If the stub execution raises any hardware exception caught by `extable_fixup()` / `search_exception_table()` (`xen/arch/x86/traps.c:1332,1375,1473,1789`; `xen/arch/x86/extable.c:90-142`), `invoke_stub()` (`xen/arch/x86/x86_emulate/private.h:737-738`) jumps to `emulation_stub_failure:` at `x86_emulate.c:8615`.
7. `x86_emul_rmw()` returns `X86EMUL_stub_failure` (`-2`, `x86_emulate.c:8616`) without calling `put_stub(stub)`. `hvmemul_rmw()` returns `X86EMUL_stub_failure` (`hvm/emulate.c:1573`), `x86_emulate()` jumps to `emulation_stub_failure:` (`x86_emulate.c:8136-8137`), skips the `#MF`/`#XM` early returns (`8379-8386`), and executes `gprintk(XENLOG_INFO, "  stub: %"__stringify(MAX_INST_LEN)"ph\n", stub.func);` (`x86_emulate.c:8391-8392`) with `stub.func == NULL`.
8. `gprintk()` -> `printk()` -> `vprintk_common()` (`xen/drivers/char/console.c:1013-1017`) disables local IRQs, acquires `console_lock`, and unconditionally calls `vsnprintf()` *before* `printk_prefix_check()` filters by log level. `pointer()` (`xen/common/vsprintf.c:337-377`) handles `%15ph` without checking `arg == NULL` and dereferences `hex_buffer[0]`.

### What the attacker controls and what goes wrong

In `x86_emul_rmw()` (`xen/arch/x86/x86_emulate/x86_emulate.c:8488-8515,8614-8617`):

```c
    case rmw_cmpccxadd:
    {
        struct x86_emulate_stub stub = {};
        uint8_t *buf = get_stub(stub);
        typeof(s->vex) *pvex = container_of(buf + 1, typeof(s->vex),
                                            raw[0]);
        unsigned long dummy;

        buf[0] = 0xc4;
        *pvex = s->vex;
        pvex->b = 1;
        pvex->r = 1;
        pvex->reg = 0xf; /* rAX */
        buf[3] = ctxt->opcode;
        buf[4] = 0x11; /* reg=rDX r/m=(%RCX) */
        place_ret(&buf[5]);

        *eflags &= ~EFLAGS_MASK;
        invoke_stub("",
                    _POST_EFLAGS("[eflags]", "[mask]", "[tmp]"),
                    "+m" (*dst), "+d" (s->ea.val),
                    [tmp] "=&r" (dummy), [eflags] "+g" (*eflags)
                    : "a" (*decode_vex_gpr(s->vex.reg, ctxt->regs, ctxt)),
                      "c" (dst), [mask] "i" (EFLAGS_MASK));

        put_stub(stub);
        break;
    }
...
#if defined(__XEN__) && defined(__x86_64__)
 emulation_stub_failure:
    return X86EMUL_stub_failure;
#endif
```

And in `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1275,8132-8138,8378-8396`):

```c
    struct x86_emulate_stub stub = {};
...
        state->stub_exn = &stub_exn;
        rc = ops->rmw(dst.mem.seg, dst.mem.off, dst.bytes, &_regs.eflags,
                      state, ctxt);
#ifdef __XEN__
        if ( rc == X86EMUL_stub_failure )
            goto emulation_stub_failure;
#endif
...
 emulation_stub_failure:
    if ( stub_exn.info.fields.trapnr == X86_EXC_MF )
        generate_exception(X86_EXC_MF);
    if ( stub_exn.info.fields.trapnr == X86_EXC_XM )
    ...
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

And in `xen/drivers/char/console.c:1013-1017` and `xen/common/vsprintf.c:337-377`:

```c
    local_irq_save(flags);
    rspin_lock(&console_lock);
    state = &this_cpu(state);

    (void)vsnprintf(buf, sizeof(buf), fmt, args);
```

```c
    case 'h': /* Raw buffer as hex string. */
    {
        const uint8_t *hex_buffer = arg;
...
        for ( i = 0; ; )
        {
            /* Each byte: 2 chars, 0-padded, base 16, no hex prefix. */
            str = number(str, end, hex_buffer[i], 16, 2, -1, ZEROPAD);
```

Consequences of this defect:
- **Unconditional Ring-0 NULL-pointer dereference and host panic on any `rmw_cmpccxadd` stub exception (`shown`):** because `x86_emul_rmw()` uses a local `stub` while `x86_emulate()`'s `emulation_stub_failure:` prints `x86_emulate()`'s own uninitialized `stub.func` (`NULL`) via `%15ph` in `gprintk()`, `vsnprintf()` runs before log-level filtering with IRQs disabled and `console_lock` held and reads `hex_buffer[0]` at address `0x0`, causing a fatal Ring-0 `#PF` (`panic("FATAL PAGE FAULT")`) instead of injecting `#UD` or calling `domain_crash(current->domain)`.
- **Skipped `put_stub(stub)` on `emulation_stub_failure:` (`shown`):** `x86_emul_rmw()` jumps past `put_stub(stub)` (`8513`) when returning `X86EMUL_stub_failure` (`8616`). For HVM/PVH vCPUs on x86-64, `map_domain_page()` returns directmap VA (`xen/arch/x86/domain_page.c:73,78`), so `unmap_domain_page()` is a no-op (`domain_page.c:176`) and no mapcache slot leaks today; it remains a broken cleanup path if ever invoked under PV mapcache (`inferred`).

What the attacker controls: the HVM/PVH guest controls the instruction bytes (`s->vex.w`, `s->vex.x`, `s->vex.reg`, `ctxt->opcode` in `0xe0..0xef`), the target linear address (including sub-page / cache-line alignment when `hvmemul_map_linear_addr()` returns `mapping`), and register/memory values. However, under standard hardware conditions, the 5-byte `CMP<cc>XADD` stub on a valid writable Xen mapping (`mapping` or `&data`) does not fault unless a hardware exception occurs inside the stub—for example `#AC` if host BIOS/firmware enabled Intel split-lock detection (`MSR_TEST_CTRL.SPLITLOCK_DETECT`, bit 29, which Xen defines at `msr-index.h:28` and blocks guests from accessing at `msr.c:134,437`, but never clears at boot) when the guest targets a 64-byte cache-line-straddling guest RAM address. (Note: if firmware leaves `SPLITLOCK_DETECT` enabled, non-stub `COND_LOCK` and `xchg` paths in `x86_emul_rmw()` would also raise an unhandled Ring-0 `#AC` directly.)

### Preconditions under Qubes defaults and unknowns

- Domain type: 64-bit HVM or PVH qube (including driver domains such as `sys-net`/`sys-usb`; PV64 stub domains do not set `ops->rmw`).
- Config/XSM: XSM is disabled (`# CONFIG_XSM is not set`); `CONFIG_HVM=y`; `# CONFIG_HVM_FEP is not set`; `# CONFIG_DEBUG is not set`.
- Host hardware and CPU policy: requires an Intel host CPU advertising `X86_FEATURE_CMPCCXADD` (CPUID `07h.01h:EAX[7]`) *and* `vcpu_has_cmpccxadd()` enabled in the guest's CPU policy (`x86_emulate.c:6834`).
- Stub fault trigger: requires an exception during execution of the 5-byte `CMP<cc>XADD` stub (e.g., host firmware enabling `MSR_TEST_CTRL.SPLITLOCK_DETECT` bit 29 on a cache-line-straddling access, or an unexpected `#UD`/`#MC`).
- Could not establish from source alone: (1) whether libvirt's `<cpu mode='host-passthrough'>` in `qubes-core-admin/templates/libvirt/xen.xml:24` opts guests into lower-case `a` (`max_policy`-only) features like `CMPCCXADD` when calling `libxl` (the unpacked libvirt `libxl_conf.c` source is not present under `/srv/qubes-lab/repos/qubes-core-libvirt/`); (2) whether any `CMPCCXADD`-capable Intel silicon raises `#UD` if guest `s->vex.x == 0` is copied into the SIB-less `ModRM=0x11` stub at `x86_emulate.c:8497` (standard Intel VEX rules state `VEX.X` is ignored in 64-bit mode when no SIB byte is present, and Xen's BMI1/BMI2 stubs at lines `6912` and `6948` also copy `vex.x` unchanged).

### Decisive observation for a lab test

On a Xen `r44` (4.22.0) host with `CMPCCXADD` available to both host and a 64-bit HVM/PVH guest, if any exception is raised inside `x86_emul_rmw()`'s `rmw_cmpccxadd` `invoke_stub()` (for instance `#AC` with `MSR_TEST_CTRL.SPLITLOCK_DETECT=1` on a 64-byte cache-line-straddling guest RAM operand, or `#UD` if `VEX.X=0` were rejected), Xen's serial console logs `exception <trapnr> (ec=...) in emulation stub (line 8511)` followed immediately by `FATAL PAGE FAULT` at `CR2=0000000000000000` inside `vsnprintf`/`pointer` (called from `gprintk` at `x86_emulate.c:8391-8392`) and a host panic, rather than logging the stub bytes and either injecting `#UD` or crashing only the guest domain.

### Duplicate search

- Upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `dev-qubes` 4.23-unstable):
  - `git log -L :x86_emul_rmw:xen/arch/x86/x86_emulate/x86_emulate.c` and `git log -S X86EMUL_stub_failure` show `rmw_cmpccxadd` was introduced in commit `3d65f1c072` (`x86emul: support CMPccXADD`, 2024-09-12) and only touched by `2eb1132f79` (`XSA-469`, `place_ret()`).
  - Still unfixed at HEAD `119f9b8f47`: `x86_emulate.c:8679-8680` still returns `X86EMUL_stub_failure` without `put_stub(stub)` and `x86_emulate.c:8455-8456` still passes `stub.func` (`NULL`) to `gprintk("%15ph")`.
- `xsa-history.tsv`: lists `XSA-469` (`2eb1132f7963`) and `XSA-375` (`45f59ed88653`) for stub execution in `x86_emulate.c`, neither of which addresses `emulation_stub_failure` / `stub.func == NULL`.
- Tracker grep (`/srv/qubes-lab/tracker` on `aws`):
  - No match for `x86_emul_rmw` or `rmw_cmpccxadd` defects.
  - `/srv/qubes-lab/tracker/verification/adversarial-review/fourth-pass/w2-2-xen-pv-hvm-emul-result.json:196` noted only the omitted `put_stub(stub)` on `xen/arch/x86/x86_emulate/fpu.c:481 emulation_stub_failure` ("debug-only mapcache leak ... non-QSB") and missed both `x86_emul_rmw()` (not present in Xen 4.19.6) and the Ring-0 NULL-pointer dereference in `x86_emulate.c:8391-8392`.

### Comparison with r43

- `r43` (`/srv/lanes/xenwave/trees/r43/xen/arch/x86/x86_emulate/x86_emulate.c:8500-8666`) does **not** have `rmw_cmpccxadd` or `emulation_stub_failure:` in `x86_emul_rmw()` (commit `3d65f1c072` was added after Xen 4.19).
- However, `r43` **does** have the same `emulation_stub_failure:` `gprintk("%15ph", stub.func)` NULL-dereference pattern for the `x86emul_fpu()` variant (`xen/arch/x86/x86_emulate/fpu.c:486-487` -> `x86_emulate.c:8485-8486` in `r43`).

### Variants

Checked `xenidx.py similar r44:xen/arch/x86/x86_emulate/x86_emulate.c:x86_emul_rmw` (top 15) and `xenidx.py query --tree r44 "emulation_stub_failure X86EMUL_stub_failure invoke_stub get_stub put_stub"` (top 15), plus full `grep` of `get_stub|put_stub|invoke_stub|X86EMUL_stub_failure` across `xen/arch/x86/x86_emulate/`:
- **`xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu` (query rank 14, lines 92, 486-487) — SAME DEFECT:** declares a local `struct x86_emulate_stub stub = {};`, omits `put_stub(stub)` at `emulation_stub_failure:` (`fpu.c:486-487`), and returns `X86EMUL_stub_failure` to `x86_emulate.c:2074-2076` -> `8114-8115` -> `8378-8392`, where `x86_emulate()`'s local `stub.func` is `NULL`. Unlike `rmw_cmpccxadd`, `#MF` and `#XM` are handled before line 8391 (`x86_emulate.c:8379-8386`), so only a non-`#MF`/non-`#XM` stub exception in `x86emul_fpu()` reaches the `NULL` dereference at `8391-8392`. Present in `r43`, `r44`, and upstream `dev-qubes`.
- **`xen/arch/x86/x86_emulate/x86_emulate.c:x86_emulate` (similar rank 2, query rank 2):** its own direct `invoke_stub()` calls use `x86_emulate()`'s local `stub` (non-NULL `stub.func`), and `done:` calls `put_stub(stub)` (`8373`), so direct `x86_emulate()` stub failures do not hit `stub.func == NULL`.
- **`xen/arch/x86/x86_emulate/{0fc7.c,0fae.c,0f01.c,blk.c}` (similar ranks 3, 5, 8):** checked via grep; none of these helpers use `get_stub()`/`invoke_stub()` or return `X86EMUL_stub_failure`.
- **`xen/arch/x86/hvm/emulate.c:{hvmemul_rmw,hvmemul_cmpxchg,_hvm_emulate_one}` (similar ranks 4, 9; query rank 15):** do not use emulation stubs directly; `hvmemul_rmw` properly calls `hvmemul_unmap_linear_addr()` before returning `rc`.
- **`xen/arch/x86/pv/emul-priv-op.c:io_emul_stub_setup` (query rank 1):** uses its own PV I/O stub and does not share `X86EMUL_stub_failure`.

### Optional features, modes, and parameters

- `X86_FEATURE_CMPCCXADD` (guest CPUID policy `vcpu_has_cmpccxadd()` and host `cpu_has_cmpccxadd`):
  - Xen default: **off by default** in `hvm_def_cpu_policy` — `xen/include/public/arch-x86/cpufeatureset.h:308` marks `CMPCCXADD` with lower-case `a` ("Can be opted-in to, but not available by default", lines `70-75`), and `tools/libs/guest/xg_cpuid_x86.c:312,479,601` initializes guests from `XEN_SYSCTL_cpu_policy_hvm_default`; `tools/libs/light/libxl_cpuid.c` defines no named `cmpccxadd` flag.
  - Qubes default: `unknown` whether libvirt's `<cpu mode='host-passthrough'>` (`qubes-core-admin/templates/libvirt/xen.xml:24`) maps to `hvm_default` or opts into `hvm_max` features including `CMPCCXADD` (unpacked libvirt `libxl_conf.c` is not in `/srv/qubes-lab/repos/qubes-core-libvirt/`).
  - Guest-changeable: no (dom0/toolstack controls guest CPUID policy).
- `MSR_TEST_CTRL.SPLITLOCK_DETECT` (Intel split-lock `#AC` at CPL 0, one possible fault trigger inside the stub):
  - Default: `0` on Intel CPU reset; Xen neither enables nor clears bit 29 (`xen/arch/x86/include/asm/msr-index.h:28`, `xen/arch/x86/msr.c:134,437`); BIOS/firmware configuration can set it (`unknown` on arbitrary user hardware).
  - Guest-changeable: no (`MSR_TEST_CTRL` RDMSR/WRMSR injects `#GP` at `xen/arch/x86/msr.c:134,437`).
- `CONFIG_HVM` / HVM or PVH guest mode:
  - Qubes default: on (`CONFIG_HVM=y` in `xen/.config`; AppVMs default to PVH and HVM qubes / `sys-net` / `sys-usb` default to HVM in `qubes-core-admin/templates/libvirt/xen.xml:38-55`).
  - Guest-changeable: no.
- `CONFIG_HVM_FEP` (forced emulation prefix):
  - Qubes default: off (`# CONFIG_HVM_FEP is not set` in `xen/.config`); not required because HVM/PVH guests reach `hvm_emulate_one()` via MMIO exits, log-dirty pages, or multi-vCPU RIP races.
  - Guest-changeable: no.

### Ratings

- `defect: high` — The code in `x86_emul_rmw()` (`8488-8515,8614-8617`) combined with `x86_emulate()` (`8136-8137,8391-8392`) is demonstrably broken: returning `X86EMUL_stub_failure` skips `put_stub(stub)` and unconditionally passes `x86_emulate()`'s uninitialized `NULL` `stub.func` to `gprintk("%15ph")`, which unconditionally dereferences `NULL` in `vsprintf.c:377` while `console_lock` is held and IRQs are disabled, turning a stub-failure recovery/domain-crash path into a Ring-0 hypervisor panic.
- `trigger under Qubes defaults: low` — Reaching the fault path requires both (1) a `CMPCCXADD`-capable Intel host CPU with `vcpu_has_cmpccxadd()` opted into the guest CPU policy (off in Xen's `hvm_def_cpu_policy` due to lower-case `a` in `cpufeatureset.h:308`; exact effect of libvirt `host-passthrough` on opt-in features is unverified), and (2) an actual hardware exception inside the valid 5-byte `CMP<cc>XADD` stub on a valid writable Xen mapping (such as `#AC` if host firmware enabled `MSR_TEST_CTRL.SPLITLOCK_DETECT` bit 29, which defaults to 0 on CPU reset).
