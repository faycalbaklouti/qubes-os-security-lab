# Bug-Class Checklist — Chunk X44-0203 (`r44`)

Files covered:
- `xen/include/xen/argo.h:1-43` (3 functions)
- `xen/include/xen/bitmap.h:1-295` (16 functions)
- `xen/include/xen/bitops.h:1-447` (22 functions)
- `xen/include/xen/bug.h:1-169` (1 function)
- `xen/include/xen/console.h:1-62` (1 function)
- `xen/include/xen/cpumask.h:1-474` (39 functions)

Note on `scope.tsv` accuracy:
- `xen/include/xen/argo.h` is marked class `G` because `xen/common/domain.c` is class `G`, but `CONFIG_ARGO` is disabled in `xen/.config` (so all three functions are empty/`return 0` stubs) and their callers (`domain_create`, `_domain_destroy`, `domain_kill`, `domain_soft_reset`) are dom0/boot lifecycle paths rather than direct guest entry points.
- `xen/include/xen/console.h` is accurately class `G`: `hvm_print_line` (`xen/arch/x86/hvm/hvm.c:583`, I/O port `0xE9`) is registered for every HVM/PVH domain (`hvm.c:706`), whereas `guest_console_write` (`xen/drivers/char/console.c:791`) is blocked for unprivileged guests by `xsm_console_io` (`CONFIG_VERBOSE_DEBUG` is off).
- `xen/include/xen/bug.h` is class `G` via `dump_execution_state()` in `vtd/dmar.h:133` and `x86_emulate/decode.c:52`; `run_in_exception_handler` takes only a compile-time constant symbol (`"i"` constraint).
- `xen/include/xen/bitmap.h`, `xen/include/xen/bitops.h`, and `xen/include/xen/cpumask.h` are accurately class `G` at the file level, with 16 unbuilt inline definitions and 7 boot/CPU-hotplug/dom0-only inline definitions.

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `bitmap_bytes(nbits)` and `BITS_TO_LONGS(nbits)` (`xen/include/xen/bitmap.h:101`, `xen/include/xen/types.h:27-28`) across all callers of `bitmap_zero`, `bitmap_fill`, `bitmap_copy`, `bitmap_and`, `bitmap_or`, `bitmap_andnot`, `bitmap_complement`, `bitmap_equal`, `bitmap_intersects`, `bitmap_subset`, `bitmap_empty`, `bitmap_full`, `bitmap_weight`, and `bitmap_set`. Although `BITS_TO_LONGS(nbits)` adds `BITS_PER_LONG - 1` (63) in 32-bit `unsigned int` arithmetic and would wrap for `nbits >= 0xffffffc1`, every caller passes a small internal constant (`HVM_MAX_VCPUS`, `X86_IDT_VECTORS`, `MAX_NUMNODES`, `MAX_APICS`, `0x10000`, `sizeof(...) * 8`) or bounded internal count (`nr_cpumask_bits == 256`, `nr_cpu_ids <= 256`, `d->max_vcpus`, `mb->num`).
- Checked `bitmap_switch` (`bitmap.h:103-111`) and `BITMAP_LAST_WORD_MASK(nbits)` (`bitmap.h:95-99`). Every use of `BITMAP_LAST_WORD_MASK` guards against `nbits == 0` (`switch(nlongs)` in `bitmap_fill`, `bitmap_switch` zero branch, or `bits % BITS_PER_LONG` in `xen/common/bitmap.c`). Observed that the compile-time constant `nbits == 0` branch in `bitmap_intersects` (`bitmap.h:197`) returns `-1` (truthy) whereas `__bitmap_intersects(..., 0)` returns `0`, and `bitmap_equal`/`bitmap_subset`/`bitmap_empty`/`bitmap_full` return `-1` instead of `1`; no caller passes constant `0` (all callers use `nr_cpu_ids >= 1`, `MAX_NUMNODES >= 1`, or `MAX_APICS >= 256`).
- Checked `bitmap_set` (`bitmap.h:243-255`) passing `unsigned int nbits` to `__bitmap_set(..., int len)`. Only two callers exist (`xen/arch/x86/hvm/vmx/vvmx.c:586-587`), both with compile-time aligned constants `start=MSR_X2APIC_FIRST (0x800)`, `nbits=0x100` on 1024-byte `read_low`/`write_low` arrays, hitting the `memset` fast path cleanly within bounds.
- Checked `BITOP_MASK(nr)` and `BITOP_WORD(nr)` (`xen/include/xen/bitops.h:10-12`) with signed `int nr` in `generic_test_bit` (`bitops.h:113-120`). On x86, `generic_test_bit` is only invoked by `arch_test_bit` (`asm/bitops.h:293-297`) when `__builtin_constant_p(nr)` is true (non-negative compile-time constants). Checked `__test_and_set_bit`, `__test_and_clear_bit`, and `test_bit` (`bitops.h:132-211`) and sampled guest-reachable callers (`emulate.c:3021`, `hpet.c:425`, `irq.c:98,133,216,238`, `paging.c:315-316`, `iommu.c:588`): all enforce element size via `bitop_bad_size(addr)` and bound bit indices at call sites.
- Checked shift counts in `ror8`, `ror32`, `rol32`, `GENMASK`, `GENMASK_ULL`, `ffs`, `ffsl`, `fls`, `flsl`, `hweightl`, `hweight32`, `hweight64`, and `ilog2` (`bitops.h:24-443`). `ror8` (`bitops.h:422-425`) does not mask `shift` (`shift & 7`), so `shift > 8` would underflow `8 - shift`; however, its sole caller `vpic_get_priority` (`xen/arch/x86/hvm/vpic.c:59`) passes `vpic->priority_add`, which every guest-reachable update (`vpic.c:153,208,276,284`) sets to `0` or masks with `& 7` (`0..7`). For `shift == 0`, `uint8_t` promotes to 32-bit `int` so `value << 8` is well-defined (`0..0xff00`) before truncation to `uint8_t`. (Note: dom0-only `vpic_check` in `vpic.c:446-455` does not reject 4-bit `priority_add >= 8` on HVM restore, which is trusted dom0 input outside the Qubes guest threat model.) `ror32` is called only with compile-time constants in `2..25` from `sha2-256.c` (boot/dom0 AMD microcode). `for_each_set_bit` x86 callers (`mm.c:3434`, `emulate.c:3007`, `vpic.c:231`, `cpu-policy.c:244`, `xstate.c:634,664`) all pass unsigned types.
- Checked `is_console_printable(unsigned char c)` (`xen/include/xen/console.h:57-60`) and `xen/lib/ctype.c`: parameter is `unsigned char` (`0..255`), safely indexing the 256-byte `_ctype[]` array without negative-index underflow.
- Checked `cpumask_of(cpu)` (`xen/include/xen/cpumask.h:280-286`) against `cpu_bit_bitmap[65][4]` (`xen/common/cpu.c:34-42`): with `CONFIG_NR_CPUS=256` and `BITS_PER_LONG=64`, `p - cpu / 64` stays strictly within array indices `1..259` for every `0 <= cpu < 256`. Checked `cpumask_next` (`cpumask.h:214-222`) for `n == -1` and `n == nr_cpu_ids - 1`, and `cpumask_any` (`cpumask.h:252-268`) for `w == 0` / `w == 1` (guards `w > 1` before `get_random() % w`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in the six headers:
  - `bitmap_fill` (`bitmap.h:131`): indexes `dst[nlongs - 1]` using internal `nbits`.
  - `generic_test_bit` (`bitops.h:117`): compile-time constant `nr` only.
  - `is_console_printable` (`console.h:59` -> `_ctype[(int)(unsigned char)(c)]`): `c` is guest-controlled on port `0xE9` (`hvm.c:583`), already typed `unsigned char` (domain is naturally `0..255`, matching the exact 256-entry `_ctype[]` table size so no out-of-bounds speculation beyond `_ctype` is possible).
  - `cpumask_of` (`cpumask.h:282-285`): indexes `cpu_bit_bitmap` with internal physical CPU IDs (`smp_processor_id()`, `v->processor`, etc.), never a guest-controlled array index.
- Leads produced: none.

## c. Guest memory reads (double fetch, unchecked guest handles, `copy_from_guest` / `copy_to_guest`)
- None of the six headers read or write guest memory or use guest handles (`argo.h`, `bitmap.h`, `bitops.h`, `bug.h`, `console.h`, `cpumask.h` operate exclusively on hypervisor memory or registers). Declarations for `xenctl_bitmap_to_bitmap`, `bitmap_to_xenctl_bitmap`, `cpumask_to_xenctl_bitmap`, and `xenctl_bitmap_to_cpumask` live here, while their implementations live in `xen/common/bitmap.c` (outside this chunk).
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked concurrency behavior of atomic vs non-atomic helpers in `bitops.h` (`__test_and_set_bit`, `__test_and_clear_bit`, `test_bit`) and `cpumask.h` (`cpumask_*` vs `__cpumask_*`, `cpumask_any`, `free_cpumask_var`).
- Checked `cpumask_any` (`cpumask.h:252-268`) under concurrent mask clearing: if `srcp` loses bits between `cpumask_weight` and the loop, `cpumask_next` returns `nr_cpu_ids`, `if ( next >= nr_cpu_ids ) break;` exits immediately, and `cpumask_any` returns the last observed valid `cpu < nr_cpu_ids` without OOB or infinite loop.
- Checked `BUG_FRAME` / `run_in_exception_handler` (`bug.h:91-109`): emits static `.bug_frames.0` entry with compile-time constant handler `fn`; `traps.c:1352-1371` and `common/bug.c:45-52` execute `fn(regs)` and advance `rip` past the 1-byte `UDB` instruction.
- Checked `free_cpumask_var` (`cpumask.h:344-347`) and `FREE_CPUMASK_VAR` (`cpumask.h:350`): thin wrappers around `xfree` / `XFREE`.
- Leads produced: none.

## e. Reference counts (leaks and underflows on error paths)
- None of the six headers acquire, manipulate, or release domain, page, or grant reference counts. `alloc_cpumask_var` / `cond_alloc_cpumask_var` / `zalloc_cpumask_var` / `cond_zalloc_cpumask_var` (`cpumask.h:316-342`) return `bool` (`*mask != NULL`) so callers handle allocation failure cleanly; `cond_alloc_cpumask_var` / `cond_zalloc_cpumask_var` only touch zero-initialized `per_cpu` slots in `CPU_UP_PREPARE`.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `argo_init` (`argo.h:28-31`, returns 0 no-op), `alloc_cpumask_var` / `zalloc_cpumask_var` (`cpumask.h:316-333`, store `NULL` on OOM and return `false`), `cond_alloc_cpumask_var` / `cond_zalloc_cpumask_var` (`cpumask.h:322-342`, keep `*mask == NULL` on OOM and return `false`; if already allocated, `cond_zalloc_cpumask_var` clears it and returns `true`).
- Checked `BUG_FRAME` (`bug.h:91-97`) and `run_in_exception_handler` (`bug.h:106-109`): no partial state mutation.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in the six headers:
  - `bitmap_fill` (`bitmap.h:120-134`), `bitmap_zero`/`bitmap_copy` (`bitmap.h:113-142`): fixed-size `memset`/`memcpy` on bounded internal bitmaps.
  - `cpumask_last` (`cpumask.h:224-233`) and `cpumask_any` (`cpumask.h:252-268`): loops strictly increase `cpu` and terminate in at most `nr_cpu_ids <= 256` steps.
  - `for_each_set_bit` (`bitops.h:301-305`): clears lowest set bit on every iteration (`__v &= __v - 1`), terminating in at most 64 iterations.
  - `bitmap_for_each` (`bitmap.h:280-283`) and `for_each_cpu` (`cpumask.h:378-381`): strictly advancing bit search over bounded internal bitmaps.
- Leads produced: none.

## h. `ASSERT()`-only checks (gone in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked `xen/include/xen/bug.h:113-147` against `xen/.config`: `# CONFIG_DEBUG is not set`, so `NDEBUG` is defined in Qubes release builds, compiling `ASSERT()` and `ASSERT_UNREACHABLE()` to no-ops while `BUG()`, `BUG_ON()`, and `WARN_ON()` remain active.
- Checked `cpumask_check(cpu)` (`xen/include/xen/cpumask.h:81-85`): relies solely on `ASSERT(cpu < nr_cpu_ids)`, which vanishes in release builds. Audited callers of `cpumask_set_cpu`, `__cpumask_set_cpu`, `cpumask_clear_cpu`, `__cpumask_clear_cpu`, `cpumask_test_cpu`, `cpu_online`, `cpu_possible`, `cpu_present`, `cpumask_next`, `cpumask_of` across guest-reachable hypervisor code (`hvm/`, `pv/`, `common/`, `mm/`): every caller passes an internal physical CPU ID (`smp_processor_id()`, `v->processor`, iterator values) or performs an explicit runtime check (`cpu >= nr_cpu_ids` in `domain.c:2475`, `cpu.c:159`) before calling into `cpumask.h`.
- Checked `BUG()`/`BUG_ON()` usage inside the six headers: none of the 82 functions contain `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- None of the six headers copy data to a guest.
- Checked `alloc_cpumask_var` (`cpumask.h:316-320`) vs `zalloc_cpumask_var` (`cpumask.h:329-333`): `alloc_cpumask_var` uses `_xmalloc(32, 8)` (uninitialized) and callers overwrite the mask before use (`cpumask_setall`, `cpumask_copy`, `xenctl_bitmap_to_bitmap`); `cpumask_equal`/`cpumask_intersects`/`cpumask_subset`/`cpumask_empty`/`cpumask_weight` always mask trailing bits above `nr_cpu_ids`.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPU state
- Checked `BITS_PER_LONG` (`64`), `BITOP_BITS_PER_WORD` (`32`), `CONFIG_NR_CPUS` (`256`), and `CONFIG_COMPAT=y` / `# CONFIG_PV32 is not set` in `r44/xen/.config`:
  - `ffs64`, `fls64`, `hweight64` (`bitops.h:239-340`) all take the `BITS_PER_LONG == 64` path; `ffs64` and `fls64` are unbuilt.
  - `cpumask.h` selects `#if NR_CPUS > 2 * BITS_PER_LONG` (`256 > 128`, dynamic `cpumask_var_t` allocation) and `#else` for `NR_CPUS > 4 * BITS_PER_LONG` (`256 > 256` false, so `nr_cpumask_bits == 256`).
  - `is_console_printable` (`console.h:57-60`) is reachable from HVM and PVH guests via port `0xE9` (`hvm_print_line`), and not from PV stub domains via `CONSOLEIO_write` (blocked by `xsm_console_io` under `!CONFIG_VERBOSE_DEBUG`).
- Leads produced: none.

## k. XSM checks (privileged operations reachable by stubdom or driver domain)
- None of the six headers implement hypercalls or privilege boundaries.
- Verified that `console.c:827` invokes `xsm_console_io(XSM_OTHER, current->domain, cmd)` (`xen/include/xsm/dummy.h:257-268`), which rejects unprivileged `CONSOLEIO_write` under `!CONFIG_VERBOSE_DEBUG`, while `hvm_print_line` (`hvm.c:564-599`) intentionally allows HVM/PVH port `0xE9` debug logging gated by `is_console_printable` and `guest_printk` (`XENLOG_G_DEBUG`).
- Verified dom0-only reachability of `argo.h` stubs (`domain_create`/`domain_kill`/`domain_soft_reset`), `ror32` (`XENPF_microcode_update`), and `cpumask_last` (`platform_hypercall`, `sysctl`, `cpupool`).
- Leads produced: none.

## l. Chunk XSA history and variant check
- `xsa-history.tsv` records no XSAs directly touching any of the six chunk headers (`argo.h`, `bitmap.h`, `bitops.h`, `bug.h`, `console.h`, `cpumask.h`).
- Checked related header XSA-307 (`7442006b9f09` on `xen/arch/x86/include/asm/bitops.h`: shift-by-width UB in `find_next_{,zero_}bit` when `offset >= size`):
  - Verified `cpumask_next(n, srcp)` (`cpumask.h:214-222`) relies on `find_next_bit(srcp->bits, nr_cpu_ids, n + 1)` which retains the XSA-307 `if ( o__ >= s__ ) r__ = s__;` guard (`asm/bitops.h:343`).
  - Audited every shift expression in the six headers (`BITMAP_LAST_WORD_MASK`, `BITMAP_FIRST_WORD_MASK`, `BITOP_MASK`, `GENMASK`, `GENMASK_ULL`, `rol32`, `ror8`, `ror32`, `bug.h` line shifts) for shift-by-width or negative-shift UB: no built guest-reachable path can trigger out-of-range shift counts.
- Leads produced: none.
