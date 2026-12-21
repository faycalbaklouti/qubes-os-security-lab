# Summary: XF44-0189 (Chunk X44-0189, r44)

## Scope
Reviewed all 6 files (1,468 lines, 54 functions) in Xen `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue):
- `xen/common/bitmap.c:1-474` (23 functions)
- `xen/common/bug.c:1-93` (1 function)
- `xen/common/notifier.c:1-91` (3 functions)
- `xen/common/preempt.c:1-40` (2 functions)
- `xen/common/radix-tree.c:1-731` (23 functions)
- `xen/common/random.c:1-39` (2 functions)

## Counts
- functions: 54
- clean: 28
- lead: 0
- unreachable: 23
- not-built: 3

Per-file breakdown:
- `xen/common/bitmap.c`: 8 clean, 13 unreachable, 2 not-built (`#ifdef __BIG_ENDIAN`)
- `xen/common/bug.c`: 1 clean
- `xen/common/notifier.c`: 3 unreachable (`__init` or boot/CPU-hotplug/dom0-only)
- `xen/common/preempt.c`: 1 unreachable (`in_atomic` only referenced inside `#if 0`), 1 not-built (`ASSERT_NOT_IN_ATOMIC`, `#ifndef NDEBUG` with `CONFIG_DEBUG` off)
- `xen/common/radix-tree.c`: 18 clean, 5 unreachable (3 uncalled helpers, 2 `__init`)
- `xen/common/random.c`: 1 clean, 1 unreachable (`__init`)

## Leads by confidence
- high: 0
- medium: 0
- low: 0

No guest-triggerable, stub-domain-triggerable, or driver-domain-triggerable security defects were found under Qubes OS defaults.

## Non-security notes (outside threat model)
- Dom0-only regression in `xen/common/bitmap.c:402-409` (`bitmap_to_xenctl_bitmap`): gated by `XSM_PRIV` (dom0 only), introduced by commit `288c4641c8` (present in `r44` and upstream 4.23-unstable, absent in `r43`). When `0 < guest_bytes < xen_bytes`, line 402 reads `bytemap[(nbits - 1) / 8]` instead of `bytemap[copy_bytes - 1]` and writes it to guest offset `copy_bytes - 1`. Also noted dom0-only 32-bit `DIV_ROUND_UP` wrap at `bitmap.c:388,431` for `nr_bits >= 0xfffffff9U` and unpreempted zero-fill loop at `bitmap.c:412-414`.
- `scope.tsv` reachability corrections: `xen/common/notifier.c` (all 3 functions boot/CPU-hotplug/dom0-only) and `xen/common/preempt.c` (no functions called in release Qubes build) are over-broadly marked class `G` in `scope.tsv`.

## Verification
- `ledger_check.py X44-0189 LEDGER.tsv`: `OK X44-0189 rows=54`
- `LEDGER.times`: 54 incremental entries recorded in source order (`2026-12-21T03:37:05Z` to `2026-12-21T03:47:05Z`)

## Model record
- Source review, caller/RCU/bug-class analysis, `r43`/upstream comparison, and deliverable drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks occurred).
