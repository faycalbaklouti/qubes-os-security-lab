# Summary — XF44-0203 (Chunk X44-0203, `r44`)

## Scope
- Chunk: `X44-0203` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` queue) | class `G` | priority `G10`
- Files reviewed (1,490 lines, 82 functions):
  - `xen/include/xen/argo.h:1-43` (3 functions)
  - `xen/include/xen/bitmap.h:1-295` (16 functions)
  - `xen/include/xen/bitops.h:1-447` (22 functions)
  - `xen/include/xen/bug.h:1-169` (1 function)
  - `xen/include/xen/console.h:1-62` (1 function)
  - `xen/include/xen/cpumask.h:1-474` (39 functions)

## Function Counts
- Total functions: 82
- `clean`: 59
- `lead`: 0
- `unreachable`: 7 (`get_count_order`, `ror32`, `cpumask_test_and_set_cpu`, `cpumask_complement`, `cpumask_last`, `cond_alloc_cpumask_var`, `cond_zalloc_cpumask_var`)
- `not-built`: 16 (`bitmap_xor`, `bitmap_clear`, `generic__test_and_set_bit`, `generic__test_and_clear_bit`, `generic__test_and_change_bit`, `__test_and_change_bit`, `ffs64`, `fls64`, `get_bitmask_order`, `rol32`, `__cpumask_test_and_set_cpu`, `cpumask_xor`, `cpumask_full`, and the `#else` `NR_CPUS <= 2 * BITS_PER_LONG` variants of `alloc_cpumask_var`, `zalloc_cpumask_var`, `free_cpumask_var`)

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## `scope.tsv` Reachability Check
- `xen/include/xen/argo.h` is classified `G` in `scope.tsv` because `xen/common/domain.c` is class `G`, but `CONFIG_ARGO` is disabled in `xen/.config` (so all three definitions are no-op stubs) and all three callers (`domain_create`, `_domain_destroy`/`domain_kill`, `domain_soft_reset`) are dom0/boot lifecycle paths rather than direct guest entry points.
- `xen/include/xen/console.h` is accurately class `G`: `hvm_print_line` (`xen/arch/x86/hvm/hvm.c:583`, port `0xE9`) is reachable from HVM and PVH guests under Qubes defaults; `guest_console_write` (`xen/drivers/char/console.c:791`) is dom0-only under `!CONFIG_VERBOSE_DEBUG`.
- `xen/include/xen/bug.h`, `xen/include/xen/bitmap.h`, `xen/include/xen/bitops.h`, and `xen/include/xen/cpumask.h` are accurately class `G` at the file level.

## Verification
- `python3 /srv/lanes/xenwave/ledger_check.py X44-0203 LEDGER.tsv`: `OK X44-0203 rows=82` (exit 0).
- `LEDGER.times`: 82 timestamped entries matching all 82 functions in source order.

## Model Record (from session transcript)
- Source review, caller/input tracing, bug-class checklist, ledger, and internal lane reports: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallback occurred).
- No submitted code, patches, or public prose were written in this lane.
