# Bug-Class Checklist — Chunk X43-0007 (`xen/arch/x86/usercopy.c:1-160`, tree `r43`)

Scope reviewed: all 160 lines and all 5 C functions in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/usercopy.c` (`copy_to_guest_ll`, `copy_from_guest_ll`, `copy_to_guest_pv`, `clear_guest_pv`, `copy_from_guest_pv`), plus the self-inclusion block at lines 142-150 producing `copy_to_unsafe_ll` and `copy_from_unsafe_ll`.

## a. Sizes, counts, and indices from a guest
- Checked all 5 functions (`usercopy.c:17,37,80,97,132`) taking `unsigned int n` and returning `unsigned int`.
- Verified `n == 0` behavior across `copy_to_guest_ll` (17-35), `copy_from_guest_ll` (37-65), `copy_to_guest_pv` (80-85), `clear_guest_pv` (97-116), and `copy_from_guest_pv` (132-140): `rep movsb` / `rep stosb` with `%rcx == 0` perform zero iterations and return `0`; `memset(to, 0, 0)` on `access_ok` rejection returns `0`.
- Checked 32-bit `unsigned int n` loading into 64-bit `%rcx` via `[cnt] "+c" (n)` (`usercopy.c:29,58,109`): because `n` arrives in `%edx` (3rd arg) or `%esi` (2nd arg in `clear_guest_pv`), `movl %edx/%esi, %ecx` zero-extends `%rcx`, keeping `%rcx <= 0xffffffff`.
- Checked 64-bit-to-32-bit truncation across callers of `__copy_to_guest_pv`/`__copy_from_guest_pv` (`asm/uaccess.h:252,293`) and `copy_to_guest`/`copy_from_guest`/`clear_guest` macros (`xen/guest_access.h:62-185`): audited variable-count callers across `r43` (`hvm/dm.c:39,621`, `common/dm.c:38`, `common/memory.c:1343,1351,1810-1818`, `arch/x86/mm.c:3428,4733,4749,4831`, `pv/descriptor-tables.c:128`, `drivers/char/console.c:363,637`, `common/bitmap.c:398`, `common/kernel.c:670,683,718`, `common/guestcopy.c:22`, `pv/emul-priv-op.c:186,724,1298`, `pv/ro-page-fault.c:41,54,103`, `pv/emul-inv-op.c:24,34`, `pv/iret.c:58`, `mm/paging.c:491`); all reachable callers bound transfer sizes far below `UINT_MAX`.
- Checked `access_ok(addr, size)` (`asm/x86_64/uaccess.h:47-52`) boundary wrap-around: `__addr_ok(addr)` allows `< (1UL<<47)` or `>= HYPERVISOR_VIRT_END` (`0xffff880000000000`). With `DF == 0` and `n <= 0xffffffff`, sequential byte-granular `rep movsb`/`rep stosb` starting below `1UL<<47` hits non-canonical `0x0000800000000000` (`#GP`) before crossing the 128 TiB non-canonical hole into `HYPERVISOR_VIRT_START` (`0xffff800000000000`), and starting at `>= HYPERVISOR_VIRT_END` wraps past `2^64` into `[0, 0xfffffffe]` in guest low space, never reaching `HYPERVISOR_VIRT_START`.
- Checked `is_compat_arg_xlat_range(addr, size)` (`asm/x86_64/uaccess.h:19-24`): `size` is `unsigned int`, so `__off + (unsigned long)size` cannot overflow 64 bits; additionally `PERDOMAIN_ALT_VIRT_START` (PML4 slot 4) is never mapped for PV64 domains (`arch/x86/mm.c:1692`) and `CONFIG_PV32` is disabled in Qubes `xen/.config`.
- Leads produced: none.

## b. Guest-controlled array indices and speculative hardening
- Checked all lines of `usercopy.c:1-160`: no array indexing occurs in this file.
- Checked speculative guest-pointer hardening under `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (confirmed enabled in `trees/r43/xen/.config`): `copy_to_guest_ll` (`usercopy.c:24`), `copy_from_guest_ll` (`usercopy.c:44`), and `clear_guest_pv` (`usercopy.c:105`) all run `guest_access_mask_ptr` (`asm/asm-defns.h:73-108`) branchlessly before accessing guest memory.
- Verified `guest_access_mask_ptr` instruction-by-instruction across all 15 address boundary regions (`0x0`, `PERDOMAIN_ALT_VIRT_START`, `0x00007fffffffffff`, non-canonical low/high combinations, `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)`, `>= HYPERVISOR_VIRT_END`): every address in `[0xffff800000000000, 0xffff87ffffffffff]` is mapped to `[0xffff000000000000, 0xffff07ffffffffff]` (non-canonical with bit 47 clear), all non-canonical inputs remain non-canonical with bit 47 clear, and valid canonical guest addresses remain unchanged.
- Verified `GUARD` drops `guest_access_mask_ptr` only for `copy_to_unsafe_ll` and `copy_from_unsafe_ll` (`usercopy.c:142-148`), which are not called on guest pointers (`copy_to_unsafe` has zero callers in `r43`; `copy_from_unsafe` has one caller `traps.c:1206` on active kernel text with constant size 2, bypassing `_ll`).
- Leads produced: none.

## c. Guest memory double fetch and unchecked guest handles
- Checked `copy_to_guest_ll` (`usercopy.c:26`), `copy_from_guest_ll` (`usercopy.c:46`), and `clear_guest_pv` (`usercopy.c:106`): each executes a single forward `rep movsb` / `rep stosb` pass, touching every guest byte at most once (no double fetch).
- Checked `copy_to_guest_pv` (`usercopy.c:82`), `clear_guest_pv` (`usercopy.c:99`), and `copy_from_guest_pv` (`usercopy.c:135`): each validates the guest pointer with `access_ok()` before access.
- Checked `__copy_to_guest_pv` / `__copy_from_guest_pv` callers (`asm/uaccess.h:252,293` -> `copy_to_guest_ll` / `copy_from_guest_ll`): even if an external caller omits `guest_handle_okay()`, `guest_access_mask_ptr` in `copy_*_guest_ll` still converts any Xen VA in `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)` into a faulting non-canonical address.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use after free
- Checked all 5 functions (`usercopy.c:1-160`): no locks acquired/released, no RCU critical sections, no heap allocations or domain/vCPU object lifetimes managed here (only `current` read inside `ARG_XLAT_START(current)` within `access_ok()`).
- Checked concurrent guest page-table changes by another vCPU of a PV64 domain during `rep movsb`/`rep stosb`: unmapping or marking a guest page read-only causes `#PF` (with `CR0.WP=1` set at boot in `boot/trampoline.S:106` and `efi/efi-boot.h:257`), which `do_page_fault` (`traps.c:1655`) recovers via `_ASM_EXTABLE` without invoking PV writable-pagetable emulation (`traps.c:1562` requires `guest_kernel_mode(v, regs)`).
- Checked Direction Flag (`DF`) safety across Xen (`arch/x86/include/asm/asm_defns.h:226` `cld` in `SAVE_ALL`, `arch/x86/string.c:50-52` `std; rep movsb; cld`, `arch/x86/traps.c:154-156` `std; 1: rep movsb; 2: cld` with `_ASM_EXTABLE(1b, 2b)`): `DF` is always clear on entry to `usercopy.c`.
- Leads produced: none.

## e. Reference counts
- Checked all 5 functions (`usercopy.c:1-160`): no page, domain, or grant reference counts are acquired or released.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked SMAP `stac()` / `clac()` pairing in `copy_to_guest_ll` (`usercopy.c:21,32`), `copy_from_guest_ll` (`usercopy.c:41,62`), and `clear_guest_pv` (`usercopy.c:103,112`): all `_ASM_EXTABLE` targets jump to `2:` (or `6:` then `jmp 2b`) immediately before `clac()`, so `EFLAGS.AC` is always cleared on both success and fault; exception/interrupt entries in `x86_64/entry.S` execute `clac` on entry and restore `RFLAGS` via `iretq`.
- Checked `clear_guest_pv` (`usercopy.c:104-111`): inline `asm volatile` omits `"memory"` clobber, but `stac()` and `clac()` expand to `alternative()` (`asm/alternative.h:123-124`) which includes a `"memory"` clobber, and `clear_guest_pv` has no C memory operations before or after the asm.
- Checked `copy_from_guest_ll` `.fixup` (`usercopy.c:48-57`): on fault during `rep movsb`, saves remaining count `%[cnt]` into `%k[from]`, zeroes remaining uncopied destination bytes `[%rdi .. %rdi + %rcx - 1]` with `rep stosb`, restores `%[cnt]` from `%k[from]`, jumps to `2:`, clears AC, and returns remaining byte count.
  - Noted two non-triggerable implementation quirks checked during review:
    1. `xchg %%eax, %[aux]` / `xor %%eax, %%eax` / `xchg %[aux], %%eax` (`usercopy.c:50-53`) is a 32-bit `xchg` without an `"ax"` clobber; if `[aux]` were not `%eax` and `%rax` held a live 64-bit value across the asm, the fixup path would zero bits 63:32 of `%rax`. Checked `meta/r43/build/dwarf-functions.tsv` and `xen/.config` (no LTO): `copy_from_guest_ll` and `copy_from_unsafe_ll` are built strictly outline, have no live `%rax` across the asm (they return `n` in `%eax` immediately after `clac()`), and GCC assigns `%eax` to `[aux]`; even `copy_from_guest_pv` (`usercopy.c:132-140`) holds nothing live in `%rax` across `__copy_from_guest_pv`.
    2. `rep stosb` at `usercopy.c:52` has no `_ASM_EXTABLE` entry, so a fault on writing destination `to` (contrary to the comment in `asm/uaccess.h:18`) would not be caught; verified all callers pass valid hypervisor destination buffers (never guest-controlled).
- Checked `copy_from_guest_pv` (`usercopy.c:135-139`): on `access_ok` failure, zeroes the full `n`-byte destination buffer via `memset(to, 0, n)` and returns `n`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all 5 functions (`usercopy.c:1-160`): leaf memory-copy helpers with no loops of their own and no hypercall continuation logic.
- `rep movsb` and `rep stosb` remain interruptible by hardware interrupts (`IF=1`), and hypercall callers bound copy sizes per iteration and call `hypercall_preempt_check()`.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `usercopy.c:1-160`: contains no `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` statements.
- Checked exception handlers reachable from `1: rep movsb` / `1: rep stosb`:
  - `do_page_fault` (`traps.c:1600-1668`): `PFEC_shstk` cannot arise on data copies; `PFEC_reserved_bit` cannot be set in validated PV guest page tables; `smap_fault` cannot trigger with `AC=1` from `stac()`; real faults hit `extable_fixup(regs, false)` (`traps.c:1655`) and return cleanly.
  - `do_general_protection` (`traps.c:1261-1333`): non-canonical/masked guest pointers raise `#GP(0)` (`X86_XEC_EXT == 0`), hitting `gp_in_kernel` -> `extable_fixup(regs, true)` (`traps.c:1327`; `printk` disabled since `CONFIG_DEBUG` is off in Qubes `xen/.config`).
  - `do_debug` (`traps.c:1918-2025`): guest hardware data watchpoints on `to`/`from` trigger a trap `#DB` (not instruction breakpoint fault), handled cleanly with ratelimited `gprintk` and return without livelock or `ASSERT_UNREACHABLE()`.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked `copy_to_guest_ll` (`usercopy.c:17-35`) and `copy_to_guest_pv` (`usercopy.c:80-85`): copy only caller-provided source buffer `from` of length `n`, allocating no structures or padding locally.
- Checked `copy_from_guest_ll` (`usercopy.c:52`) and `copy_from_guest_pv` (`usercopy.c:138`): zero-fill uncopied destination bytes on fault or `access_ok` rejection, preventing callers from exposing uninitialized Xen memory.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH paths; other vCPUs
- Checked `asm/guest_access.h:16-35`: HVM and PVH guests (`is_hvm_vcpu(current)`) dispatch to `copy_to_user_hvm` / `copy_from_user_hvm` / `clear_user_hvm`, never `usercopy.c`. Only PV domains (under Qubes defaults: PV64 stub domains and dom0) execute `usercopy.c`'s guest helpers.
- Checked `trees/r43/xen/.config`: `CONFIG_PV32` is not set (`# CONFIG_PV32 is not set`), so 32-bit PV domains cannot be created under Qubes defaults; `PERDOMAIN_ALT_VIRT_START` (PML4 slot 4) is never installed in PV64 L4 page tables (`arch/x86/mm.c:1692`).
- Checked `xen/compat.h:52-133`: 32-bit HVM compat hypercalls route through `raw_copy_*_guest` -> `copy_*_user_hvm`, not `usercopy.c`.
- Checked cross-vCPU state: `usercopy.c` operates strictly on `current`'s page tables and `current`'s `ARG_XLAT_START` calculation, touching no other vCPU state.
- Leads produced: none.

## k. XSM and `scope.tsv` reachability verification
- Checked `usercopy.c:1-160`: contains no privileged operations and no `xsm_*` checks; authorization is enforced by callers.
- Checked `scope.tsv` entry for `r43` `xen/arch/x86/usercopy.c` (class `G`, note: `hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers`):
  - Class `G` is accurate at the file level because PV64 stub domains reach `copy_to_guest_ll`, `copy_from_guest_ll`, `copy_to_guest_pv`, and `copy_from_guest_pv` via PV hypercalls and PV traps/emulation (`emul-inv-op.c`, `emul-priv-op.c`, `iret.c`, `ro-page-fault.c`).
  - Refinements compared to the broad file note: (1) HVM and PVH qubes do not reach `usercopy.c` (they use `copy_*_user_hvm`); (2) `clear_guest_pv` is unreachable by any untrusted domain under Qubes defaults because its only built callers are dom0-only `XEN_DOMCTL_shadow_op` / `do_paging_domctl_cont` (gated by `xsm_domctl` -> `XSM_PRIV` at `domctl.c:568`, `paging.c:766`, `dummy.h:171`) and boot-only `libelf-loader.c:165` (`coverage/llvm.c:136` is unbuilt with `CONFIG_COVERAGE=n`); (3) self-included twins `copy_to_unsafe_ll` and `copy_from_unsafe_ll` have no runtime callers in `r43` (`copy_to_unsafe` is unused; `copy_from_unsafe` at `traps.c:1206` uses constant size 2 and takes the inline `case 2` fast path in `asm/uaccess.h:380`).
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: lists `-` (no XSAs recorded) for `xen/arch/x86/usercopy.c`.
- Checked upstream Xen git history (`/srv/qubes-lab/repos/xen` on `aws`): verified that speculative guest-access hardening (`4dc1815991`, `guest_access_mask_ptr`) and byte-granular fault-count correction (`67a8e5721e`, replacing multi-byte string ops with `rep movsb`/`rep stosb` so partial-fault remaining counts are exact for CR2 computation) are both already present and intact in `r43`.
- Leads produced: none.
