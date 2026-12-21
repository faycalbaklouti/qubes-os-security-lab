# Bug-Class Audit Checklist - Chunk X44-0177

Chunk scope:
- `xen/arch/x86/include/asm/asm_defns.h:1-410` (2 functions: `clac`, `stac`; plus assembly/C macros `SAVE_ALL`, `RESTORE_ALL`, `PUSH_AND_CLEAR_GPRS`, `POP_GPRS`, `GET_STACK_END`, `GET_CPUINFO_FIELD`, `GET_CURRENT`, `CR4_PV32_RESTORE`, `_ASM_EXTABLE`, `UNLIKELY_*`, `safe_swapgs`)
- `xen/arch/x86/include/asm/atomic.h:1-239` (28 functions: `read_u{16,32,64}_atomic`, `write_u{8,16,32,64}_atomic`, `add_u{16,32}_sized`, `atomic_*`, `_atomic_*`; plus `read_atomic`, `write_atomic`, `add_sized`, `atomic_xchg` macros)
- `xen/arch/x86/include/asm/bitops.h:1-514` (22 functions: `set_bit`, `variable_set_bit`, `constant_set_bit`, `clear_bit`, `variable_clear_bit`, `constant_clear_bit`, `variable_change_bit`, `constant_change_bit`, `change_bit`, `test_and_set_bit`, `arch__test_and_set_bit`, `test_and_clear_bit`, `arch__test_and_clear_bit`, `arch__test_and_change_bit`, `test_and_change_bit`, `variable_test_bit`, `__scanbit`, `arch_ffs`, `arch_ffsl`, `arch_fls`, `arch_flsl`, `arch_hweightl`; plus `find_first_bit`, `find_next_bit`, `find_first_zero_bit`, `find_next_zero_bit` macros)
- `xen/arch/x86/include/asm/compat.h:1-25` (1 function: `switch_compat` stub when `CONFIG_PV32` is unset)
- `xen/arch/x86/include/asm/cpu-user-regs.h:1-132` (2 functions: `msr_fold`, `msr_split`; plus `struct cpu_user_regs` and `struct fred_info` layouts)

## a. Sizes, counts and indices from a guest
- Checked `read_atomic` (`atomic.h:50-62`), `write_atomic` (`atomic.h:64-76`), and `add_sized` (`atomic.h:78-88`): all dispatch strictly by `sizeof(*(p))` in `{1, 2, 4, 8}` with a link-time `__bad_atomic_size()` trap on unsupported widths.
- Checked `set_bit`, `clear_bit`, `change_bit`, `test_and_set_bit`, `test_and_clear_bit`, `test_and_change_bit`, `variable_set_bit`, `constant_set_bit`, `variable_clear_bit`, `constant_clear_bit`, `variable_change_bit`, `constant_change_bit`, `arch__test_and_{set,clear,change}_bit`, and `variable_test_bit` (`bitops.h:33-297`, `xen/bitops.h:122-211`): all wrapper macros enforce compile-time `bitop_bad_size(addr)` (`sizeof(*(addr)) < 4`). On x86-64, `bt*l %r32, mem` interprets the bit index as a signed 32-bit offset; inspected guest-reachable callers (`event_2l.c`, `event_fifo.c`, `hvm/vmsi.c`, `hvm/vmx/vmcs.c`, `hvm/irq.c`, `hvm/viridian/time.c`) and verified bit indices are bounded prior to calling.
- Checked `find_next_bit` (`bitops.h:338-352`), `find_next_zero_bit` (`bitops.h:370-384`), and `__scanbit` (`bitops.h:308-320`): `o__ >= s__` returns `s__` before shifting `*a__ >> o__` or `~*a__ >> o__`, preventing shift-by-64 UB (XSA-307). Verified that when `s__ <= BITS_PER_LONG` and no bit is found at/after `o__`, `r__ = o__ + s__ >= s__`; checked callers (`vpci.c:48`, `vmx/intr.c:218`, `pmap.c:29`, `common/pdx.c:271-276`, `common/numa.c:481`, `cpumask.h:211-221`, `nodemask.h:193-199`, `bitmap.h:280-283`) and confirmed `o__ == 0` where exact equality `== size` is checked and `>= size` or `min_t` where `o__ > 0`.
- Checked `arch_ffs`/`arch_ffsl`/`arch_fls`/`arch_flsl` (`bitops.h:386-484`): unsigned wraparound `(unsigned int)(-1) + 1 == 0` when `x == 0`, 64-bit operand sizing `%q[res]` on the `l` variants, and `tzcnt` used only when `__builtin_constant_p(x > 0) && x > 0`.
- Checked `arch_hweightl` (`bitops.h:488-511`) and `arch_generic_hweightl` (`arch/x86/lib/generic-hweightl.c:21-61`): returns `0..64` for all 64-bit inputs.
- Checked `msr_fold` (`cpu-user-regs.h:121-124`) and `msr_split` (`cpu-user-regs.h:126-130`): unsigned 64-bit shift `(regs->rdx << 32) | regs->eax` and `(uint32_t)val` truncation have no signedness or width bugs.
- Checked `atomic_add_return` and `atomic_sub_return` (`atomic.h:123-126, 136-139`): only called with small internal constants (`_QR_BIAS` and `1`), no signed integer overflow or `-INT_MIN` UB.
- Leads produced: none.

## b. Guest-controlled array indices without nospec barriers
- Inspected every function and macro in all five headers for array indexing: only `constant_set_bit` (`bitops.h:58`), `constant_clear_bit` (`bitops.h:99`), and `constant_change_bit` (`bitops.h:123`) index an array (`((unsigned int *)addr)[nr >> 5]`), and those are only entered when `__builtin_constant_p(nr)` is true (never a guest-controlled index).
- `variable_*_bit` and atomic `*_bit` primitives operate on memory addresses/bit offsets chosen by callers; speculation hardening for guest-controlled array indices belongs at the callers' bounds checks.
- Leads produced: none.

## c. Guest memory double-fetch, unchecked handles, and copy helpers
- Checked `clac` and `stac` (`asm_defns.h:208-218`): both use `alternative()` (`alternative.h:128-131`), which expands to `asm_inline volatile (... ::: "memory")`, preventing compiler reordering of guest memory accesses outside the `stac()`/`clac()` window. Checked all callers (`copy-guest.c`, `uaccess.h`, `traps.c`, `crash.c`): every non-fatal caller pairs `stac()` with `clac()` and exception fixups return to `clac()` or `asm_domain_crash_synchronous()` (which calls `clac()`).
- Checked `read_u{16,32,64}_atomic` (`atomic.h:7-13, 30-32`) and `write_u{8,16,32,64}_atomic` (`atomic.h:15-19, 34-37`): volatile single-instruction `mov{b,w,l,q}` loads/stores prevent tearing and compiler-introduced double fetches when used on guest-shared memory (`event_fifo.c:134/143`, `event_fifo.c:302`, `domain.c:2045/2057`, `time.c:1792/1800`).
- No `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls live inside this chunk.
- Leads produced: none.

## d. Locking, barriers, RCU, races, and use-after-free
- Checked all atomic primitives in `atomic.h` and `bitops.h` for lock prefix, memory constraints, and barrier semantics:
  - `atomic_cmpxchg` (`atomic.h:110-113`), `atomic_add_return` (`123-126`), `atomic_sub_return` (`136-139`), `atomic_{sub,inc,dec}_and_test` (`141-152, 167-178, 193-204`), `atomic_add_negative` (`206-217`), and all locked bitops (`set_bit`, `clear_bit`, `change_bit`, `test_and_{set,clear,change}_bit` in `bitops.h:33-279`) emit `lock`-prefixed instructions with `"memory"` clobbers.
  - `atomic_add` (`115-121`), `atomic_sub` (`128-134`), `atomic_inc` (`154-160`), `atomic_dec` (`180-186`), and `atomic_and` (`229-235`) emit `lock`-prefixed RMW instructions without an explicit `"memory"` clobber, matching Xen's contract where lock-release callers (`_read_unlock` in `rwlock.h:139-143`, `_write_unlock` in `rwlock.h:247-248`) issue `arch_lock_release_barrier()` (`barrier()`) immediately before calling them.
  - Checked `build_add_sized` (`atomic.h:21-27`) used by `add_u16_sized` (`spinlock.c:370`) and `add_u32_sized` (`seqcount.h:106/117`): the inline asm uses `"=m" (*addr)` rather than `"+m" (*addr)` (a latent compiler dead-store-elimination hazard if a caller ever initialized `*addr` immediately before `add_sized()` with no intervening barrier). Inspected all live call sites in `r44`: `spin_unlock_common` (`spinlock.c:369-370`) places `arch_lock_release_barrier()` (`barrier()`) immediately before `add_sized(&t->head, 1)`, and `vcpu_runstate_change` (`sched/core.c:285`) modifies a zero-initialized long-lived `v->runstate_seq` under `schedule_lock` with `smp_wmb()` between begin and end. No miscompilation or race occurs in current callers.
  - Checked `_atomic_read` (`atomic.h:95-98`) and `_atomic_set` (`atomic.h:105-108`): only used in `altp2m.c:472` (under `altp2m_list_lock` with `domain_pause_except_self`) and `altp2m.c:147` (during single-threaded domain creation).
  - Checked `arch__test_and_{set,clear,change}_bit` (`bitops.h:184-255`): non-atomic as documented; callers hold locks (`hvm/irq.c:120`, `vmap.c`, `paging.c`). Note the minor `volatile` cast-away in `*(int *)addr` (later fixed in upstream commit `d5d126a225` as a MISRA Rule 11.8 cleanup with no functional change because the asm is `volatile` with `"+m"` and `"memory"`).
- Leads produced: none.

## e. Reference counts
- Inspected refcount primitives `atomic_inc`, `atomic_dec`, `atomic_dec_and_test`, `atomic_cmpxchg`, and `atomic_read` (`atomic.h:90-204`) and their use in `get_domain` / `put_domain` (`sched.h:715, 723-729`), `vcpu_unpause` / `domain_unpause` (`domain.c:1579, 1656`), and `hvm/vmsi.c:719`.
- `atomic_dec_and_test` uses `lock decl` with `"+m"`, `"memory"` clobber, and `=@ccz`/`setz` flag output, accurately returning true iff the counter hits 0. No refcount leak or underflow exists in these primitives.
- Leads produced: none.

## f. Error paths leaving state half-updated
- None of the 55 inline primitives in this chunk manage multi-step state transitions or resource allocations with partial-failure cleanup paths.
- `switch_compat` (`compat.h:22`) returns `-EOPNOTSUPP` without modifying `d`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- None of the 55 functions or macros in this chunk implement loops over guest-controlled bounds or hypercall continuations.
- The only looping primitive in the chunk is `atomic_add_unless` (`atomic.h:219-227`), which is uncalled (`built=no`) in the `r44` build and performs a standard lock-free CAS retry loop on an internal `atomic_t`.
- Leads produced: none.

## h. ASSERT()-only checks, BUG(), BUG_ON(), domain_crash(), and panic()
- Checked all five headers for `ASSERT*`, `BUG*`, `domain_crash`, and `panic`:
  - `asm_defns.h:44-58` and `159-165` define `ASSERT_INTERRUPT_STATUS`, `ASSERT_INTERRUPTS_{ENABLED,DISABLED}`, and `ASSERT_NOT_IN_ATOMIC`, all compiled out under `NDEBUG` (Qubes release builds have `CONFIG_DEBUG` unset) and purely debug invariants, not guest input checks.
  - `asm_defns.h:83-89` defines assembly-time `BUILD_BUG_ON`.
  - No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` exists in any of the 55 functions.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked `SAVE_ALL` / `RESTORE_ALL` / `PUSH_AND_CLEAR_GPRS` / `POP_GPRS` (`asm_defns.h:222-376`):
  - `SAVE_ALL` zeroes all GPRs on entry (clearing speculative host register poisoning and preserving XSA-254 full-frame saving).
  - `RESTORE_ALL` with `compat=1` zeroes `%r8d`..`%r15d` (preserving XSA-214 fix) and loads 32-bit `%e*` for compat registers.
  - `PUSH_AND_CLEAR_GPRS` zeroes all 15 GPRs after pushing them.
- Checked `msr_split` (`cpu-user-regs.h:126-130`): writes `regs->rdx = val >> 32` and `regs->rax = (uint32_t)val`, zeroing the upper 32 bits of both 64-bit guest register slots so no residual host bits can leak to the guest.
- Checked `struct cpu_user_regs` and `struct fred_info` (`cpu-user-regs.h:12-119`): checked alignment and bitfield layout; the previously tracked FRED event-data copy bug (`EXP-U56`) is in `xen/arch/x86/traps.c:2578`, outside this chunk.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked `compat.h:1-25`: `CONFIG_COMPAT=y` (for 32-bit HVM/PVH hypercall translation) while `CONFIG_PV32` is unset under Qubes `r44` defaults, so `switch_compat()` is compiled as the `-EOPNOTSUPP` stub.
- Checked `asm_defns.h:222-313, 378-385`: `CR4_PV32_RESTORE` is empty when `CONFIG_PV32` is unset; `SAVE_ALL compat=1` / `RESTORE_ALL compat=1` are only used by `x86_64/compat/entry.S` (PV32, not built).
- Checked `msr_fold` / `msr_split` (`cpu-user-regs.h:121-130`): used identically across VMX and SVM HVM/PVH exits; in 32-bit guest mode on x86-64 HVM, upper 32 bits of `rdx`/`rax` are ignored by `msr_fold` and zeroed by `msr_split`, matching x86 architectural behavior for 32-bit and 64-bit modes.
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked `switch_compat` (`compat.h:22`): reachable only via `XEN_DOMCTL_set_address_size` (`arch/x86/domctl.c:552`, guarded by `xsm_domctl` in `common/domctl.c` which rejects unprivileged domains, stub domains, and driver domains under dummy XSM) or boot-time `dom0_construct`.
- All other 54 functions in this chunk are low-level assembly/atomic/bitop/MSR-register primitives with no privilege decisions of their own.
- Leads produced: none.

## l. Chunk XSA history re-check
- `xen/arch/x86/include/asm/asm_defns.h`:
  - **XSA-214** (`a5f4edebac28`): clobber `%r8..%r15` on exit to 32-bit PV guests (`RESTORE_ALL compat=1`). Verified still intact at `asm_defns.h:288-293, 301-306` (and `CONFIG_PV32` is disabled in Qubes `r44`).
  - **XSA-254** (`f9eb74789af7` + 23 commits): full `cpu_user_regs` frame save and GPR zeroing on entry (`SAVE_ALL` / `PUSH_AND_CLEAR_GPRS`), plus `spec_ctrl_asm.h` inclusion. Verified all 15 GPRs are saved and cleared in both `SAVE_ALL` (`asm_defns.h:222-265`) and `PUSH_AND_CLEAR_GPRS` (`asm_defns.h:318-355`).
  - **XSA-452** (RFDS / CVE-2023-28746): VERW flushing moved after GPR pop in exit paths (`spec_ctrl_asm.h` included via `asm_defns.h:387`). Verified `POP_GPRS` (`asm_defns.h:360-376`) preserves flags and does not introduce register reloads after VERW, and `spec_ctrl_asm.h` is still included by `asm_defns.h:387`.
- `xen/arch/x86/include/asm/bitops.h`:
  - **XSA-307** (`7442006b9f09`): `find_next_bit` and `find_next_zero_bit` must safely handle `offset >= size` without shifting by `>= 64`. Verified both macros check `if ( o__ >= s__ ) r__ = s__;` at `bitops.h:343-344` and `bitops.h:375-376` before evaluating `*a__ >> o__` or `~*a__ >> o__`. Also verified `arch/x86/bitops.c:__find_next{,_zero}_bit` are only called when `o__ < s__`.
- `atomic.h`, `compat.h`, `cpu-user-regs.h`: no prior XSAs in `xsa-history.tsv`.
- Leads produced: none.

## Reachability / `scope.tsv` discrepancy note
- `scope.tsv` marks `xen/arch/x86/include/asm/compat.h` as class `G` because its sole compiled inline function `switch_compat` is called from `xen/arch/x86/domctl.c` (class `G`, since `do_domctl` copies caller input before its XSM check). However, `switch_compat` (`compat.h:22`) is called only from `XEN_DOMCTL_set_address_size` (`domctl.c:552`, after `xsm_domctl` rejects all non-dom0 callers) and `dom0_construct` (`pv/dom0_build.c:455`, boot-only), and returns `-EOPNOTSUPP` unconditionally because `CONFIG_PV32` is unset. Thus `switch_compat` is unreachable by any untrusted guest, stub domain, or driver domain under Qubes defaults (`D0`/`BOOT` in effective reachability).
- The other four headers (`asm_defns.h`, `atomic.h`, `bitops.h`, `cpu-user-regs.h`) are genuinely class `G` as listed in `scope.tsv`.
