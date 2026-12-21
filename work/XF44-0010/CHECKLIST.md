# CHECKLIST — X44-0010 (`xen/arch/x86/lib/copy-guest.c:1-152`)

Tree: `r44` (`/srv/lanes/xenwave/trees/r44`), class `G`.

## Scope and Reachability Note Verification (`scope.tsv`)

`scope.tsv` lists `xen/arch/x86/lib/copy-guest.c` as class `G` with note:
> "hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"

Verification against code under Qubes OS defaults (AppVMs are PVH, driver domains are HVM/PVH, HVM qubes use a PV64 Linux stub domain, `CONFIG_PV=y`, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_XSM` unset):
- `copy_to_guest_ll`, `copy_from_guest_ll`, `copy_to_guest_pv`, `copy_from_guest_pv` are reachable from PV64 stub domains (`!is_hvm_vcpu(current)` in `xen/arch/x86/include/asm/guest_access.h:16-35` and direct PV emulation callers in `pv/emul-priv-op.c`, `pv/emul-inv-op.c`, `pv/iret.c`, `pv/ro-page-fault.c`). HVM and PVH domains take `copy_*_user_hvm()` instead and never execute `copy-guest.c`.
- `clear_guest_pv` is not reachable from any untrusted guest, stub domain, or driver domain under Qubes defaults: its only built callers are `paging_log_dirty_op()` (`xen/arch/x86/mm/paging.c:503`, gated by `xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550` and `xen/arch/x86/mm/paging.c:746`) and `elf_load_image()` (`xen/common/libelf/libelf-loader.c:165`, called only from `dom0_construct_pv()` at boot). `xen/common/coverage/llvm.c:190` is not built (`CONFIG_COVERAGE` unset).
- `xen/arch/x86/lib/copy-unsafe.c:12` also `#include`s `copy-guest.c` with `GUARD` redefined to `UA_DROP` to emit `copy_to_unsafe_ll` and `copy_from_unsafe_ll` (neither is reachable with arbitrary guest inputs: `copy_to_unsafe` has no callers in r44, and the sole `copy_from_unsafe` call in `xen/arch/x86/traps.c:1353` passes constant size `1`, using the inline macro path in `uaccess.h:377`).

## Bug-Class Pass

### (a) Sizes, counts, and indices from a guest
- Checked `n` (`unsigned int`) in `copy_to_guest_ll` (`:17`), `copy_from_guest_ll` (`:37`), `copy_to_guest_pv` (`:80`), `clear_guest_pv` (`:97`), and `copy_from_guest_pv` (`:132`).
- Checked width narrowing from `unsigned long n` in `__copy_to_guest_pv` (`uaccess.h:252,273`) and `__copy_from_guest_pv` (`uaccess.h:293,314`) to `unsigned int n` in `copy_*_guest_ll`, and `raw_copy_*_guest` macros (`xen/include/xen/guest_access.h:68,78,90,138,144,152`). In the `rep movsb`/`rep stosb` inline assembly (`copy-guest.c:29,58,109`), `[cnt]` is bound as `"+c" (n)` (`unsigned int`), so the compiler writes `%ecx` (which zero-extends `%rcx` in 64-bit mode) before `rep movsb`/`rep stosb`. Checked all PV64 callers passing variable `nr` (`copy_to_guest*`, `copy_from_guest*`, `__copy_*`): hypercall/emulation callers bound sizes well below `UINT_MAX`.
- Checked pointer wraparound in `access_ok(addr, size)` (`x86_64/uaccess.h:47-53`): `__addr_ok(addr)` checks `addr < (1UL << 47) || addr >= HYPERVISOR_VIRT_END`. Sequential forward accesses (`DF=0`) starting below `1UL<<47` hit the non-canonical hole (`0x0000800000000000..0xffff7fffffffffff`) and fault (`#GP`) before reaching `HYPERVISOR_VIRT_START` (`0xffff800000000000`); accesses starting at or above `HYPERVISOR_VIRT_END` (`0xffff880000000000`) wrap around past `0xffffffffffffffff` to `0x0`, staying in guest space. With `CONFIG_PV32` unset and `PERDOMAIN_ALT_VIRT_START` (`PML4_ADDR(4)`) `< 1UL << 47`, `is_compat_arg_xlat_range(addr, size)` is subsumed by `__addr_ok(addr)` (and for PV64 domains `mm.c:1688` does not even populate PML4 slot 4).
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all five functions (`copy-guest.c:17-140`) for array indexing and speculative pointer abuse. No array indexing occurs in `copy-guest.c`.
- Checked speculative guest pointer hardening (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`): `copy_to_guest_ll` (`:24`), `copy_from_guest_ll` (`:44`), and `clear_guest_pv` (`:105`) all invoke `guest_access_mask_ptr` (`asm-defns.h:64-97`) branchlessly on the guest address operand before `rep movsb`/`rep stosb`. Verified the bit arithmetic (`mov $(HYPERVISOR_VIRT_END-1), s1; mov $47, s2; cmp ptr, s1; cmovnb s2, s1; xor s2, s2; btr s1, ptr; rcr $1, s2; or s2, ptr`) across all canonical/non-canonical/hypervisor address ranges: every address in `[0xffff800000000000, 0xffff87ffffffffff]` has bit 47 cleared and bit 63 set (non-canonical with bit 47 = 0), preventing speculative loads/stores from Xen VA space even if `access_ok()` is bypassed speculatively.
- Leads produced: none.

### (c) Guest memory read twice (double fetch), unchecked handles, and `copy_*` / `__copy_*` / `guest_handle_okay`
- Checked all five functions in `copy-guest.c:1-152`. Each `copy_*` function performs a single pass (`rep movsb` / `rep stosb`); no double fetch occurs inside `copy-guest.c`.
- Checked `copy_to_guest_pv` (`:82`), `clear_guest_pv` (`:99`), and `copy_from_guest_pv` (`:135`): all call `access_ok()` before copying.
- Checked direct callers of `__copy_to_guest_pv` and `__copy_from_guest_pv` (`emul-priv-op.c:190,661,729,1325`, `emul-gate-op.c:143,295,363`, `ro-page-fault.c:42`): all validate via `pv_emul_virt_to_linear()`, `__addr_ok()`, or validated `iobmp` handles, and `copy_*_guest_ll` also applies `guest_access_mask_ptr` unconditionally under `GUARD=UA_KEEP`.
- Checked inline assembly register constraints and exception `.fixup` blocks in `copy_to_guest_ll` (`:22-31`), `copy_from_guest_ll` (`:42-61`), and `clear_guest_pv` (`:104-111`):
  - In `copy_from_guest_ll` (`copy-guest.c:48-61`), the `.fixup` handler at lines 50 and 53 executes `xchg %%eax, %[aux]` and `xchg %[aux], %%eax` (32-bit operand width because `unsigned dummy;` gives `[aux]` 32-bit register form such as `%edx` or `%eax`), with `xor %%eax, %%eax` in between, without declaring `"rax"`/`"ax"` in the asm clobber list. On x86-64, any 32-bit write to `%eax` zero-extends into `%rax`, so when the compiler allocates `[aux]` to a register other than `%eax` (which happens whenever `%rax` is live across the inline asm, e.g., if `copy_from_guest_ll` is inlined into a caller), the `.fixup` path silently zeroes bits `63:32` of `%rax` on a guest-triggered page fault. Even when `[aux]` is allocated to `%eax` (as in GCC 14.3.1's out-of-line compilation of `copy-guest.o`), `xchg %eax, %eax` + `xor %eax, %eax` + `xchg %eax, %eax` leaves `%rax` zeroed (which only happens to be benign because the compiler knows `[aux]` = `%eax` is an output operand).
  - Checked `clear_guest_pv` (`:104-111`): lacks `"memory"` clobber on its `asm_inline volatile`, but is bracketed by `stac()` (`:103`) and `clac()` (`:112`), both of which expand via `alternative()` (`xen/arch/x86/include/asm/alternative.h:128-131`) to `asm_inline volatile (... ::: "memory")`, providing compiler memory barriers on both sides.
- Leads produced: **X44-0010-01** (`xen/arch/x86/lib/copy-guest.c:50`).

### (d) Locking, RCU, teardown races, and use-after-free
- Checked all five functions (`copy-guest.c:1-152`). None acquires or releases locks, touches RCU state, or dereferences domain/vCPU heap objects (`copy_to_guest_pv`/`clear_guest_pv`/`copy_from_guest_pv` reference `current` only via `is_compat_arg_xlat_range`, which GCC folds out when `PERDOMAIN_ALT_VIRT_START < 1UL<<47`).
- Checked SMAP AC-flag state across interrupts/exceptions: `stac()` sets `EFLAGS.AC`, and `clac()` clears it on both normal completion and `.fixup` recovery (`copy-guest.c:21,32,41,62,103,112`). On any interrupt/exception during `rep movsb`/`rep stosb`, hardware saves `RFLAGS` and Xen's entry paths clear AC (`clac` / FRED), restoring `RFLAGS.AC` on `iretq`, and extable fixups jump back to label `2:` immediately before `clac()`.
- Leads produced: none.

### (e) Reference counts
- Checked all five functions (`copy-guest.c:1-152`). None acquires or drops page, domain, or grant references.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked fault/error paths in all five functions:
  - `copy_to_guest_ll` (`:26-34`) and `copy_to_guest_pv` (`:80-85`): on fault during `rep movsb`, extable jumps to `2:`, executes `clac()`, and returns remaining uncopied byte count `n` (`%ecx`). On `access_ok` failure, returns full `n`.
  - `copy_from_guest_ll` (`:46-64`) and `copy_from_guest_pv` (`:132-140`): on fault during `rep movsb`, extable jumps to `6:` in `.fixup`, saves remaining count `%ecx` in `%esi` (`%k[from]`), zeroes remaining `%ecx` bytes at `%rdi` (`to`) via `rep stosb` so Xen never uses uninitialized destination bytes on partial fault, restores `%ecx`, and jumps to `2:` -> `clac()` -> returns `n`. On `access_ok` failure, `copy_from_guest_pv` calls `memset(to, 0, n)` and returns `n`. However, the `.fixup` register save/restore sequence in `copy_from_guest_ll` (`:50-53`) corrupts `%rax[63:32]` when `[aux]` is not `%eax` (tracked in **X44-0010-01**).
  - `clear_guest_pv` (`:97-116`): on fault during `rep stosb`, extable jumps to `2:`, executes `clac()`, and returns remaining `n`.
- Leads produced: **X44-0010-01** (via `.fixup` error path in `copy_from_guest_ll`).

### (g) Hypercall continuations and preemption
- Checked all five functions (`copy-guest.c:1-152`). None implements hypercall continuations or loops beyond single `rep movsb`/`rep stosb` string operations; interrupts remain enabled during `rep` string instructions on x86, and preemption is handled by callers.
- Leads produced: none.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked all lines of `copy-guest.c:1-152`: contains no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`.
- Checked whether a fault in `copy-guest.c` can bypass `extable_fixup()` and hit `panic("FATAL PAGE FAULT")` (`traps.c:1797`) or `fatal_trap()` (`traps.c:1476`):
  - Faulting instruction `1:` (`rep movsb` / `rep stosb`) has an `_ASM_EXTABLE` entry in all three asm blocks (`:28,:57,:108`), which handles both `#PF` (`traps.c:1789`) and `#GP` (`traps.c:1473`, e.g., non-canonical address after `guest_access_mask_ptr`).
  - `PFEC_reserved_bit` (`traps.c:1770`) cannot be triggered by PV64 guests (Xen validates all PV PTEs).
  - SMAP violation (`traps.c:1778`) cannot occur because `stac()` precedes `1:` and `clac()` follows `2:`.
  - Checked `copy_from_guest_ll` `.fixup` (`:52`): `rep stosb` writes to Xen's destination buffer `to` (`%rdi`), which is valid hypervisor memory (and has no extable entry, as expected for kernel destinations).
  - Checked `#DB` guest hardware watchpoints: `handle_DB()` (`traps.c:2100+`) handles kernel-mode `#DB` from guest watchpoints without crashing Xen.
- Leads produced: none.

### (i) Data copied to a guest not fully initialized
- Checked `copy_to_guest_ll` (`:17-35`), `copy_to_guest_pv` (`:80-85`), and `clear_guest_pv` (`:97-116`). These are raw byte-copy and zeroing primitives; they allocate no structs of their own and copy exactly `n` bytes from the caller's `from` buffer (or write `0` bytes in `clear_guest_pv`). Struct initialization is the caller's responsibility.
- Checked `copy_from_guest_ll` (`:49-55`) and `copy_from_guest_pv` (`:138`): both properly zero-pad destination buffers on fault or `access_ok()` failure.
- Leads produced: none.

### (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Checked `is_compat_arg_xlat_range` (`x86_64/uaccess.h:19-24`) used inside `access_ok()` (`copy-guest.c:82,99,135`): `CONFIG_COMPAT=y` is enabled in Qubes (`xen/.config`), while `CONFIG_PV32` is unset. `COMPAT_ARG_XLAT_VIRT_BASE` is in PML4 slot 4 (`0x0000020000000000`, below `1UL<<47`), so `access_ok()` reduces to `__addr_ok()` (confirmed in compiled `copy-guest.o`). HVM/PVH domains use `copy_*_user_hvm()` (`guest_access.h:16-35`), never `copy-guest.c`.
- Checked cross-vCPU state: `copy-guest.c` operates only on the calling vCPU's active page tables (`CR3`), stack/registers, and local `RFLAGS.AC`. Concurrent page-table modifications by another vCPU of the same PV64 guest can only cause `#PF` on `rep movsb`/`rep stosb`, which is caught by `_ASM_EXTABLE`.
- Leads produced: none.

### (k) XSM checks
- Checked privilege gating of callers reaching `copy-guest.c`. `copy-guest.c` itself contains low-level memory copy primitives with no XSM checks; XSM checks belong to the hypercall handlers. Verified that `clear_guest_pv`'s only runtime caller (`paging_log_dirty_op`) is behind `xsm_domctl(XSM_PRIV)` (`domctl.c:550`, `paging.c:746`), blocking stub and driver domains.
- Leads produced: none.

### (l) Chunk's own XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/lib/copy-guest.c` (and `r43`'s `xen/arch/x86/usercopy.c`) have `-` (no direct XSA entries). Related header `xen/arch/x86/include/asm/uaccess.h` has `XSA-451` (`91f5f7a91549(+4)`), and git history shows speculative-hardening commit `4dc1815991` ("x86/PV: harden guest memory accesses against speculative abuse") and byte-granular fault-accounting fix `67a8e5721e` ("x86/PV: simplify (and thus correct) guest accessor functions").
- Verified both fixes in `copy-guest.c`: `guest_access_mask_ptr` is present on all three guest-accessing asm blocks (`:24,:44,:105`), and all three use single byte-granular `rep movsb` / `rep stosb` so returned uncopied byte counts match exact faulting offsets.
- Checked commit `2fdf5b2554` ("x86: streamline copying to/from user memory", 2016) which replaced `push %%rax` / `pop %%rax` in `copy_from_guest_ll`'s `.fixup` with `xchg %%eax, %[aux]` / `xchg %[aux], %%eax`, introducing **X44-0010-01**.
- Leads produced: **X44-0010-01**.
