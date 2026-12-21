# Summary — XF43-0011 (`X43-0011`: `xen/common/domain.c:1471-2223`, tree `r43`)

- **Chunk:** `X43-0011` | tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, including Qubes patches `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`) | class `G` (`G01 hypercall handlers`) | `xen/common/domain.c:1471-2223` (753 lines, 15 functions, all `built=yes`)
- **Gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0011 LEDGER.tsv` -> `OK X43-0011 rows=15`

## Counts

| Verdict | Count | Functions |
|---|---:|---|
| Total functions | 15 | all 15 in `chunks/X43-0011.tsv` |
| `clean` | 11 | `domain_soft_reset`, `vcpu_reset`, `map_guest_area`, `unmap_guest_area`, `default_initialise_vcpu`, `update_runstate_area`, `vcpu_info_populate`, `runstate_area_populate`, `pirq_get_info`, `_free_pirq_struct`, `free_pirq_struct` |
| `lead` | 2 | `common_vcpu_op`, `do_vm_assist` |
| `unreachable` | 2 | `continue_hypercall_tasklet_handler`, `continue_hypercall_on_cpu` (`CONFIG_PV_SHIM` off; all remaining callers require `XSM_PRIV` dom0) |
| `not-built` | 0 | none |

## Leads by Confidence

### High (`defect: high`, `trigger under Qubes defaults: high`)
- **`X43-0011-01`** (`xen/common/domain.c:1961`, `common_vcpu_op`): `VCPUOP_set_singleshot_timer` lacks an upper bound on `set.timeout_abs_ns` (and compares unsigned `uint64_t` against signed `NOW()`), and `VCPUOP_set_periodic_timer` (`1939`) allows `set.period_ns` up to `STIME_DELTA_MAX` (`2^62 - 1`). Large deadlines overflow `scale_delta()` / `stime2tsc()` (or `bus_scale * expire` in non-TDT mode) inside `reprogram_timer()`, causing an infinite APIC timer IRQ / `TIMER_SOFTIRQ` livelock on a host pCPU. **Duplicate:** already reported to `security@xenproject.org` on 2026-12-16 (`XEN-KITS-stime2tsc`, `EXP-U19-02`, `proofs/xenproject__xen__kits-2026-12-15/`) and logged in `r44` as `X44-0017-02` (still unfixed in `r43`, `r44`, and upstream `dev-qubes` HEAD).

### Medium (`defect: medium`, `trigger under Qubes defaults: high`)
- **`X43-0011-02`** (`xen/common/domain.c:2085`, `do_vm_assist`): Missing `array_index_nospec(type, BITS_PER_LONG)` before `test_bit(type, &valid)` (`btl` memory operand against stack variable `valid` in `DIRECTMAP_VIRT_START`, signed 32-bit bit offset addressing +/-256 MiB) and `set_bit`/`clear_bit(type, &currd->vm_assist)` (`lock; btsl`/`btrl`). Matches the exact Spectre v1 pattern Xen fixed in `guest_rdmsr_x2apic()` (`xen/arch/x86/hvm/vlapic.c:684-685`, commit `f7f7cd5c58`). **New (not in tracker or upstream):** present identically in `r43`, `r44` (`2383`), and upstream `dev-qubes` HEAD, and missed by `XSA-275`, `ENTRY-XEN-20261217`, and `XF44-0017`.

## `scope.tsv` Reachability Check Note

Class `G` is accurate. The `scope.tsv` note for `xen/common/domain.c` is the generic `G01` group summary; specifically for lines `1471-2223`, it omits `do_vm_assist` (`__HYPERVISOR_vm_assist`), `vcpu_reset` (HVM INIT IPI / stubdom S3 suspend), and `pirq_get_info` (`evtchn_op`/`physdev_op`/`bind_pt_irq`), while hypercall entry/dispatch, `sched_op`, `xen_version`, `multicall`, and guest-memory copy helpers are not in this chunk.

## Model Record

- All steps in this lane (metadata inspection, sequential 15-function source audit, `LEDGER.tsv` / `LEDGER.times`, 12-class `CHECKLIST.md`, XSA history and duplicate search, `r44` comparison, `xenidx.py` variant analysis, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`) ran on **`ai-gateway/gemini/gemini-4-neon`** (`PI_REASONING_LEVEL=xhigh`, 100% of assistant messages in session transcript, no refusal fallbacks). No submitted code or public prose was written.
