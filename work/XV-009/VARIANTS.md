# XV-009: similar-code search for the non-refuted leads of XF44-0078..0083, 0269, 0270, 0274, 0322

All 15 leads across `XF44-0078` (12), `XF44-0079` (1), `XF44-0270` (1), and `XF44-0322` (1) were not refuted (`3` `needs-lab`, `8` `code-note`, `4` `duplicate`). Across these 15 leads we ran 8 `xenidx.py similar` searches (covering `x86_emulate`, `x86emul_fpu`, `x86emul_get_fpu`, `x86_emul_rmw`, `vmce_intel_wrmsr`, `vmce_intel_rdmsr`, `amd_init_ssbd`, and `core_set_legacy_ssbd`) and 30 `xenidx.py query` searches (`-k 12` on `r44`, two per non-refuted lead). The raw output is saved in `xenidx-runs.txt` in this lane directory. We also grepped across `r44/xen/` for `%ph` format strings, `invoke_stub`/`X86EMUL_stub_failure`/`emulation_stub_failure`, `"=m"` inline-asm outputs in `x86_emulate/`, `MSR_AMD64_LS_CFG`/`MSR_VIRT_SPEC_CTRL`/`legacy_ssbd`, and guest MSR array indexing in `cpu/mcheck/` and `hvm/viridian/`.

Three variant locations outside our ten chunks are recorded below, followed by the other top hits inspected and cleared.

---

## LEAD V-009-01 | xen/arch/x86/x86_emulate/fpu.c:486 | x86emul_fpu stub-failure path omits put_stub() and returns X86EMUL_stub_failure into x86_emulate() with NULL stub.func

VERDICT V-009-01: duplicate XF44-0075 (X44-0075-03; same root cause as X44-0078-02)

- Reach and defect: found via `similar r44:xen/arch/x86/x86_emulate/fpu.c:x86emul_fpu` and grep of `X86EMUL_stub_failure`. `x86emul_fpu()` (`fpu.c:92`) declares its own local `struct x86_emulate_stub stub = {};` and at `emulation_stub_failure:` (`fpu.c:486-487`) returns `X86EMUL_stub_failure` without calling `put_stub(stub)` and without populating `x86_emulate()`'s local `stub`. Back in `x86_emulate()` (`x86_emulate.c:2074-2076 -> 8114-8115 -> 8378-8392`), any exception other than `#MF` or `#XM` reaches `gprintk(XENLOG_INFO, "  stub: %"__stringify(MAX_INST_LEN)"ph\n", stub.func)` with `stub.func == NULL`, dereferencing `NULL` in `vsprintf.c:377` under `console_lock`. For `#MF` (caught at `8379`), the skipped `put_stub(stub)` is a no-op on HVM/PVH directmap (`domain_page.c:72-78,176`), and PV domains cannot reach `x86emul_fpu()` because `.get_fpu` is `NULL`.
- Newer code and earlier reports: present identically in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Already recorded as `X44-0075-03` in sibling wave lane `XF44-0075/FINDINGS.md`, and shares the `x86_emulate.c:8392` sink with `X44-0078-02`. (The earlier tracker pass `w2-2-xen-pv-hvm-emul-result.json:196` noted only the skipped `put_stub`, not the NULL `stub.func` dereference.)

---

## LEAD V-009-02 | xen/arch/x86/cpu/hygon.c:40 | init_hygon() calls amd_init_ssbd() before topology setup, sharing the unlocked MSR_AMD64_LS_CFG runtime CPU-online race on Hygon Family 18h

VERDICT V-009-02: needs-lab

- Reach: Hygon Family 18h hosts without `X86_FEATURE_AMD_SSBD` (`amd.c:661,719,766` treat Family 18h identically to AMD Family 17h and manage core-scoped `MSR_AMD64_LS_CFG` bit 10 through `ssbd_ls_cfg[core].lock` and `status->count`). An HVM/PVH guest on SMT sibling 0 controls `MSR_VIRT_SPEC_CTRL.SSBD` (`msr.c:655` -> `amd_set_legacy_ssbd()` -> `core_set_legacy_ssbd()`), while dom0 runtime CPU online (`XENPF_cpu_online`, `XEN_SYSCTL_cpu_hotplug`, or `XENPF_core_parking`) brings sibling 1 through `start_secondary()` -> `identify_cpu()` -> `init_hygon()` (`hygon.c:31-93`).
- Defect: found via `grep amd_init_ssbd` and `similar r44:xen/arch/x86/cpu/amd.c:amd_init_ssbd`. `init_hygon()` calls `amd_init_ssbd(c)` at `hygon.c:40` prior to `hygon_get_topology(c)` at `hygon.c:77`, without acquiring `ssbd_ls_cfg[core].lock` or checking `status->count`.
- Effect: identical to `X44-0322-01` on Hygon Family 18h hardware: silently clears core-shared `MSR_AMD64_LS_CFG[10]` while `status->count == 1` (disabling SSBD and desyncing the refcount), or panics Xen via `BUG_ON(!set_legacy_ssbd(c, enable))` (`amd.c:780`) or `panic("CPU feature mismatch: no legacy SSBD\n")` (`amd.c:703`) when sibling 0 toggles `MSR_VIRT_SPEC_CTRL` concurrently with sibling 1 online. Same Qubes caveats apply (`smt=off` default; dom0 initiates CPU online, though `cpu_up_helper()` runs `cpu_up()` before enforcing `!opt_smt`).
- Newer code and earlier reports: present identically in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. No XSA or tracker entry covers it (noted as a variant in `XF44-0322/FINDINGS.md`).
- What a lab check should observe: on a Hygon Family 18h SMT system lacking `AMD_SSBD` (default `opt_ssbd=0`), onlining SMT sibling 1 while an HVM/PVH guest on sibling 0 holds or toggles `MSR_VIRT_SPEC_CTRL.SSBD` clears host `MSR_AMD64_LS_CFG[10]` with `status->count == 1` or triggers the `amd.c:780` `BUG_ON` / `amd.c:703` `panic`.

---

## LEAD V-009-03 | xen/arch/x86/hvm/viridian/viridian.c:358 | guest_wrmsr_viridian() and guest_rdmsr_viridian() index vv->crash_param[] without array_access_nospec()

VERDICT V-009-03: duplicate XF44-0052 (X44-0052-01)

- Reach and defect: found via `query` for `X44-0270-01` (`guest_rdmsr_viridian` rank 8, `guest_wrmsr_viridian` rank 11). Under Viridian-enabled HVM domains (off by default for Qubes Linux qubes; enabled only for Windows HVM qubes), `guest_wrmsr_viridian()` (`viridian.c:350-360`) and `guest_rdmsr_viridian()` (`viridian.c:433-443`) handle `HV_X64_MSR_CRASH_P0..P4`, compute `idx -= HV_X64_MSR_CRASH_P0`, and index `vv->crash_param[idx]` without `array_access_nospec()` / `array_index_nospec()`, unlike `viridian_synic_rdmsr()` (`synic.c:264`) and `viridian_synic_wrmsr()` (`synic.c:154`). Architecturally bounded by the switch cases and `BUILD_BUG_ON`.
- Newer code and earlier reports: present in `r43`, `r44`, and `dev-qubes` `119f9b8f47`. Already recorded as `X44-0052-01` in sibling wave lane `XF44-0052/FINDINGS.md` (and calibration run `XFC-0003` `C-0003-02`).

---

## Other top hits inspected and cleared

- `xen/arch/x86/x86_emulate/0fae.c` (`x86emul_0fae`, rank 1 for `X44-0078-01` query / rank 2 for `x86_emulate` similar): `fxsave`/`fxrstor` (`70`), `ldmxcsr` (`86`), and `stmxcsr` (`96`) all call `get_fpu()` before executing FPU/SIMD operations; `stmxcsr` writes all 4 bytes to `dst->val` only when `dst->type == OP_MEM` (`dst->bytes = 4`), so neither the missing `get_fpu()` defect nor the partial-width `"=m"` defect applies.
- `xen/arch/x86/x86_emulate/{0f01.c,0fc7.c,blk.c}` (`x86_emulate` and `x86_emul_rmw` similar ranks 3, 5, 8, 12): none call `get_stub()`/`invoke_stub()` or return `X86EMUL_stub_failure`; `blk.c:266,268,304,306` (`fxsave`/`fxsaveq`) write the full 512-byte `*fxsr` buffer after `x86emul_0fae` called `get_fpu(X86EMUL_FPU_fpu)`.
- `xen/arch/x86/x86_emulate/x86_emulate.c:4442,4479` (`movd`/`vmovw`): uses read-write `"+m" (src.val)` (not `"=m"`) on zero-initialized `src.val` (`1271`), avoiding both stale upper GPR bytes and `"=m"` dead-store elimination.
- `xen/arch/x86/x86_emulate/x86_emulate.c:6366,6373,6379,6492,6501,6647,6656` (AVX2/AVX-512 gathers): `invoke_stub(..., "=m" (*mmvalp/index/mask))` executes full vector stores (`vmovdqa`/`vmovdqu`) and lines `6385-6386` explicitly zero any untouched upper elements.
- `xen/arch/x86/hvm/emulate.c:3050` (`hvm_dump_emulation_state`, `%*ph` grep) and `xen/arch/x86/extable.c:204`, `alternative.c:397`, `common/livepatch.c`, `common/version.c`: none pass a potentially NULL buffer to `%ph` on a guest-reachable path (`hvmemul_ctxt->insn_buf` is an inline array member).
- `xen/arch/x86/pv/iret.c:52-107` (`do_iret`, `X44-0078-09` query rank 1): explicitly masks `iret_saved.rflags` with `X86_EFLAGS_ALL & ~(X86_EFLAGS_IOPL | X86_EFLAGS_VM)` and ORs `X86_EFLAGS_IF | X86_EFLAGS_MBS` (`83-85`); `compat_iret` is compiled out (`# CONFIG_PV32 is not set`).
- `xen/arch/x86/cpu/amd.c:1241-1269` (`init_amd` erratum 793 write to `MSR_AMD64_LS_CFG`, grep hit): guarded by `if (c->family == 0x16 && c->model <= 0xf)`; Family 16h does not use `ssbd_ls_cfg` (`amd.c:719,766` restrict core-shared `ssbd_ls_cfg` to Family 17h/18h SMT) and has no SMT siblings.
- `xen/arch/x86/cpu/amd.c` (`amd_init_de_cfg`, `amd_check_bp_cfg`, `amd_init_fp_cfg`, `amd_init_spectral_chicken`) and `xen/arch/x86/hvm/svm/svm.c` (`svm_init_erratum_383`, `_svm_cpu_up`) (`X44-0322-01` similar ranks 8, 11, 12): write monotonic host-only MSR bits not dynamically toggled by guests.
- `xen/arch/x86/cpu/mcheck/vmce.c` (`bank_mce_rdmsr`, `bank_mce_wrmsr`, `X44-0270-01` similar ranks 2, 6): already tracked as `XF44-0026` (`X44-0026-01`, verified `code-note` in `XV-003`). `xen/arch/x86/cpu/mcheck/mce_amd.c` (`vmce_amd_{rd,wr}msr`, ranks 5, 11): no array indexing.
- `xen/arch/x86/msr.c:360,674` (`guest_{rd,wr}msr`), `xen/arch/x86/hvm/hvm.c:3595-3612`, `xen/arch/x86/hvm/viridian/synic.c:154,264` (`X44-0270-01` query ranks 9, 10, 12): already hardened with `array_index_nospec()` / `array_access_nospec()`.
- `xen/arch/x86/cpu/vpmu_intel.c` / `vpmu_amd.c` (`X44-0270-01` and `X44-0322-01` query hits): vPMU is disabled by default in Qubes (`vpmu=0`) and excluded from security support (`XSA-163`).
- Note on `xen/arch/x86/x86_emulate/fpu.c:434`: while auditing `x86emul_fpu()` for `X44-0078-02`, we also noticed `case 0xe0: /* fnstsw %ax */` calls `emulate_fpu_insn_memdst(0xdf, 4, dst->val)`, emitting `0xdf 0x20` (`fbld (%rax)`) rather than `0xdd 0x38` (`fnstsw (%rax)`). That distinct defect is already recorded by `XF44-0075` (`X44-0075-02`).
