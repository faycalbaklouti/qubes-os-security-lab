# Bug-Class Checklist: X44-0269

Chunk: `X44-0269` | tree `r44` | files `xen/arch/x86/cpu/mcheck/mce.h:1-248` and `xen/arch/x86/cpu/mcheck/mce_amd.c:1-342` (590 lines, 14 functions).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `mce_vendor_bank_msr()` (`xen/arch/x86/cpu/mcheck/mce.h:138-163`): `msr` (`uint32_t`) arrives from guest `ECX` via `guest_rdmsr()` (`xen/arch/x86/msr.c:216-224`) or `guest_wrmsr()` (`xen/arch/x86/msr.c:538-544`) -> `vmce_rdmsr()`/`vmce_wrmsr()` (`xen/arch/x86/cpu/mcheck/vmce.c:221,344`) -> `mce_bank_msr()` (`mce.h:169`). On Intel, `msr >= MSR_IA32_MC0_CTL2 && msr < MSR_IA32_MCx_CTL2(v->arch.vmce.mcg_cap & MCG_CAP_COUNT)` adds `MSR_IA32_MC0_CTL2` (`0x280`) and `(mcg_cap & 0xffULL)` (`[0, 255]`), producing a `uint64_t` upper bound in `[0x280, 0x37f]` with no overflow, no underflow when count is 0, and strict `<` preventing off-by-one.
- Checked `mce_bank_msr()` (`mce.h:165-172`): `msr >= MSR_IA32_MC0_CTL && msr < MSR_IA32_MCx_CTL(v->arch.vmce.mcg_cap & MCG_CAP_COUNT)` computes `0x400 + 4 * (mcg_cap & 0xffULL)` in `[0x400, 0x7fc]` (`uint64_t`), matching the 4 MSRs per bank (`CTL`, `STATUS`, `ADDR`, `MISC`) with strict `<` and no overflow. Downstream bank array indexing in `vmce.c:109,119,129,253,262,271` and `mce_intel.c:1010,1042` bounds-checks `bank < GUEST_MC_BANK_NUM` (`2`).
- Checked `mc_amd_recoverable_scan()` (`mce_amd.c:113`) and `mc_amd_addrcheck()` (`mce_amd.c:139`): `uint16_t errorcode = status & (MCi_STATUS_MCA | MCi_STATUS_MSEC)` truncates the upper 16-bit `MCi_STATUS_MSEC` (`0xffff0000ULL`) mask into `uint16_t`, leaving `MCi_STATUS_MCA` (`0xffffULL`); both functions are invoked only via host `#MC` callbacks (`mce.c:195,352`) or dom0 `do_mca`.
- Checked `amd_mcheck_init()` (`mce_amd.c:302`): loop `for ( i = 0; i < this_cpu(nr_mce_banks); i++ )` iterates over hardware bank count extracted via `MASK_EXTR(msr_content, MCG_CAP_COUNT)` (`mce.c:645`, max 255) during host CPU init.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every line of `mce.h:1-248`: zero array subscript operations exist in the file. `mce_vendor_bank_msr()` and `mce_bank_msr()` return integer booleans (`0`/`1`) without indexing arrays.
- Checked every line of `mce_amd.c:1-342`: the only array accesses are `mce_amd_quirks[i]` in `mcequirk_lookup_amd_quirkdata()` (`mce_amd.c:165-175`, bounded by `ARRAY_SIZE(mce_amd_quirks) == 2` on host boot) and constant-indexed `mc_ext->mc_msr[0..2]` in `amd_f10_handler()` (`mce_amd.c:233-239`, host `#MC` telemetry). No guest-controlled array index exists anywhere in `mce.h` or `mce_amd.c`.
- Leads produced: none.

## c. Guest memory read twice (double fetch), `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked `mce.h:1-248` and `mce_amd.c:1-342`: neither file takes guest handles, calls `copy_from_guest*` / `copy_to_guest*` / `guest_handle_okay`, or dereferences guest memory. All guest-triggered inputs arrive in CPU registers (`uint32_t msr`, `uint64_t val`) via `guest_rdmsr()`/`guest_wrmsr()`.
- Leads produced: none.

## d. Locking, lock order, RCU, races with vCPU or domain teardown, use-after-free
- Checked `mce_vendor_bank_msr()` (`mce.h:138`) and `mce_bank_msr()` (`mce.h:165`): both are called exclusively from `vmce_rdmsr()` (`vmce.c:221`) and `vmce_wrmsr()` (`vmce.c:344`) while `cur->arch.vmce.lock` is held (`vmce.c:178,311`) and with `v == current`, so `v` cannot be torn down concurrently.
- Checked `vmce_has_lmce()` (`mce.h:174-177`): called under `cur->arch.vmce.lock` from `vmce_rdmsr()` (`vmce.c:206`) and `vmce_wrmsr()` (`vmce.c:335`), and without `vmce.lock` from `guest_rdmsr()` (`msr.c:165` for `MSR_IA32_FEATURE_CONTROL`). Checked all callers of `guest_rdmsr()`: `hvm.c:1427` and `domctl.c:1190` only pass `msrs_to_send[]` entries (`hvm.c:1395-1406`, `domctl.c:1151-1158`), which omit `MSR_IA32_FEATURE_CONTROL` and all MCE MSRs; therefore `vmce_has_lmce()` only runs on `v == current` from HVM/PVH/PV `RDMSR`/`WRMSR` traps. Checked all writers of `v->arch.vmce.mcg_cap`: `vmce_init_vcpu()` (`vmce.c:49,51`), paused-domain `vmce_restore_vcpu()` (`vmce.c:80`), and write-once `HVM_PARAM_MCA_CAP` -> `vmce_enable_mca_cap()` (`vmce.c:555`, which only ORs bit 27 `MCG_LMCE_P` into the aligned 64-bit `mcg_cap`). Single aligned 64-bit load in `vmce_has_lmce()` cannot tear or cause UAF.
- Checked `mca_rdmsr()` (`mce.h:79-85`): calls `intpose_lookup()` on host `#MC`/CMCI/poll/reset and dom0 `do_mca` paths only.
- Checked `mce_amd.c`: `vmce_amd_wrmsr()`/`vmce_amd_rdmsr()` sit under `cur->arch.vmce.lock` in `vmce.c` (and cannot be reached at runtime); the remaining 8 functions run only during host CPU boot/S3-resume or host `#MC` context.
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain*`, grants)
- Checked `mce.h:1-248` and `mce_amd.c:1-342`: neither file acquires, modifies, or releases any page, domain, RCU, or grant reference counts.
- Leads produced: none.

## f. Error paths that leave state half-updated
- Checked `mce.h`: `mca_rdmsr()`, `mce_vendor_bank_msr()`, `mce_bank_msr()`, and `vmce_has_lmce()` perform no state mutations.
- Checked `mce_amd.c`:
  - `vmce_amd_wrmsr()` (`mce_amd.c:261-266`) mutates no state and always returns `1`.
  - `vmce_amd_rdmsr()` (`mce_amd.c:268-273`) sets `*val = 0` and returns `1`.
  - `amd_f10_handler()` (`mce_amd.c:209-242`) checks `mi == NULL`, `bank != 4`, `MCi_STATUS_VAL`, `MCi_STATUS_MISCV`, and `x86_mcinfo_reserve()` failure (setting `mi->flags |= MCINFO_FLAGS_UNCOMPLETE` before returning `NULL`).
  - `amd_mcheck_init()` (`mce_amd.c:320-338`, host boot/resume only) writes `MSR_PPIN_CTL` (`0x4e`, Intel) instead of `MSR_AMD_PPIN_CTL` (`0xc00102f0U`, AMD) via `wrmsr_safe()` at line 330, then re-reads `MSR_AMD_PPIN_CTL` at line 331 and clears `ppin_msr = 0` if `PPIN_ENABLE` is unset, leaving `ppin_msr` consistent with hardware state (host boot bug only).
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `mce.h:1-248` and `mce_amd.c:1-342`: neither file implements a hypercall, invokes `hypercall_create_continuation()`, or contains guest-controlled loops. The only loops in the chunk are `mcequirk_lookup_amd_quirkdata()` (`mce_amd.c:165`, 2 static table entries) and `amd_mcheck_init()` (`mce_amd.c:302`, bounded by host `nr_mce_banks <= 255` at boot/resume).
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `mce.h:1-248`: contains zero `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls. Note `mca_rdmsr()` (`mce.h:83`) executes non-safe `rdmsrl()`, invoked only on host `#MC`/poll/reset and dom0 `do_mca` paths (including `amd_f10_handler()` lines 237-239 for `MSR_F10_MC4_MISC1..3`).
- Checked `mce_amd.c:1-342`:
  - `mce_amd.c:100` (`mc_ec2type`): `BUG()` if `errorcode` lacks `MC_EC_BUS_TYPE`, `MC_EC_MEM_TYPE`, and `MC_EC_TLB_TYPE` bits; reached only via `mc_amd_recoverable_scan()` (`mce_amd.c:114`) and `mc_amd_addrcheck()` (`mce_amd.c:140`) on host hardware `#MC` or dom0-only `do_mca` (`xsm_do_mca(XSM_PRIV)` at `mce.c:1362`).
  - `mce_amd.c:153` (`mc_amd_addrcheck`): `BUG()` after an exhaustive switch over `mc_ec2type()`'s three return values; host `#MC` / dom0-only.
  - `mce_amd.c:163` (`mcequirk_lookup_amd_quirkdata`): `BUG_ON(c->x86_vendor != X86_VENDOR_AMD)`; host CPU init only, guarded by `c->x86_vendor != X86_VENDOR_HYGON` (`mce_amd.c:294`) and `mce.c:772-774` (`X86_VENDOR_AMD | X86_VENDOR_HYGON`).
  - `mce_amd.c:203` (`mcequirk_amd_apply`): `ASSERT(flags == MCEQUIRK_NONE)`; host CPU init only, compiled out in Qubes release builds (`CONFIG_DEBUG` unset), and invariant holds for `default:`.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked `mce.h`: `mce_vendor_bank_msr()`, `mce_bank_msr()`, and `vmce_has_lmce()` return scalar `int`/`bool` values and write no structs copied to guests.
- Checked `mce_amd.c`: `vmce_amd_rdmsr()` (`mce_amd.c:271`) writes the full 64-bit `*val = 0` (and cannot be reached at runtime). `amd_f10_handler()` (`mce_amd.c:224-241`) writes to `mcinfo_extended` reserved via `x86_mcinfo_reserve()` inside `mctelem` buffers, which are only fetched by dom0 via `do_mca(XEN_MC_fetch)` (`mce.c:1362,1374`).
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; state of other vCPUs
- Checked `xen/.config` in `r44`: `CONFIG_PV32` is unset (`# CONFIG_PV32 is not set`), and neither `mce.h` nor `mce_amd.c` contains 32-bit compat code.
- Checked PV vs HVM/PVH dispatch paths:
  - Both PV64 (`xen/arch/x86/pv/emul-priv-op.c:903,1072`) and HVM/PVH (`xen/arch/x86/hvm/hvm.c:3539,3673`) route through `guest_rdmsr()`/`guest_wrmsr()` (`xen/arch/x86/msr.c`), invoking `vmce_has_lmce()` (`msr.c:165`, `vmce.c:206,335`) and `mce_bank_msr()` -> `mce_vendor_bank_msr()` (`vmce.c:221,344`).
  - On AMD/Hygon, `guest_rdmsr()` (`msr.c:216-221`) and `guest_wrmsr()` (`msr.c:538-541`) do not dispatch `MSR_F10_MC4_MISC1..3` (`0xc0000408..0xc000040a`); HVM/PVH guests hit `svm.c:1730,2006` (reporting `MC4_MISC.Locked = 1ULL << 61` on read and discarding writes), while PV guests receive `#GP`. Meanwhile `0x400..0x47f` MSRs match explicit cases in `bank_mce_rdmsr()`/`bank_mce_wrmsr()` (`vmce.c:99,239`) and `0x280..0x29f` / `MSR_P5_MC_*` return `0` from `mce_vendor_bank_msr()` on AMD/Hygon, so `vmce_amd_rdmsr()` and `vmce_amd_wrmsr()` are never entered on either PV or HVM/PVH.
  - Checked cross-vCPU access: all guest-reachable calls into `mce.h` pass `v == current`.
- Leads produced: none.

## k. XSM checks (stub domain and driver domain boundaries)
- Checked `xen/.config`: `CONFIG_XSM` is unset (`# CONFIG_XSM is not set`), so the dummy policy (`xen/include/xsm/dummy.h`) applies.
- Checked `do_mca()` (`mce.c:1362`): invokes `xsm_do_mca(XSM_PRIV)` before `copy_from_guest()`, restricting `do_mca` (and thereby `intpose_add`, `x86_mc_msrinject`, `x86_mc_mceinject`, `XEN_MC_fetch`, and dom0-injected paths into `mca_rdmsr`, `mc_ec2type`, `mc_amd_recoverable_scan`, `mc_amd_addrcheck`, `amd_f10_handler`, `amd_need_clearbank_scan`) strictly to dom0 (`is_control_domain`).
- Checked `HVMOP_set_param(HVM_PARAM_MCA_CAP)` (`hvm.c:4137,4180,4370`): checks `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` and rejects self-modification (`d == current->domain` -> `-EPERM`). A PV64 stub domain can set `HVM_PARAM_MCA_CAP` once on its own target HVM domain (`vmce_enable_mca_cap()`, `vmce.c:543-559`), setting `MCG_LMCE_P` in that target domain's `v->arch.vmce.mcg_cap` if host `lmce_support` is enabled; this stays within the stubdom's own target domain and does not cross into Xen or another domain.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/cpu/mcheck/mce.h`, `xen/arch/x86/cpu/mcheck/mce_amd.c`, and all other files under `xen/arch/x86/cpu/mcheck/` have `-` (zero historical XSAs).
- Leads produced: none.
