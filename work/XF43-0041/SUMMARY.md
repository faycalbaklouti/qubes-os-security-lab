# Summary — Chunk X43-0041 (`xen/arch/x86/mm.c:4367-5523`, tree `r43`)

## Counts

- Functions reviewed: 26 (`xen/arch/x86/mm.c:4367-5523`, 1157 lines)
- `clean`: 16
- `lead`: 4 (`get_mfn_from_pfn`, `subpage_mmio_write_emulate`, `subpage_mmio_write_accept`, `mmio_ro_emulated_write`)
- `unreachable`: 4 (`subpage_mmio_ro_add_page`, `subpage_mmio_ro_remove_page`, `subpage_mmio_ro_add` — boot-only `__init`; `mmcfg_intercept_write` — dom0-only)
- `not-built`: 2 (`compat_update_va_mapping`, `compat_update_va_mapping_otherdomain` — `#ifdef CONFIG_PV32`, disabled in Qubes `xen/.config`)
- Total leads documented in `FINDINGS.md`: 5 (`X43-0041-01` through `X43-0041-05`)
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X43-0041 LEDGER.tsv` -> `OK X43-0041 rows=26`

## Leads by Confidence

### Defect: high, Trigger under Qubes defaults: low

1. **`X43-0041-03`** (`xen/arch/x86/mm.c:5191`, `subpage_mmio_write_emulate`, Qubes patch `0301`): omits `+ offset` on `addr = subpage_mmio_map_page(entry)`, writing every allowed subpage MMIO store to page offset `0..7` instead of `addr + offset`. Bypasses the subpage R/O bitmap whenever offset `0` is read-only and corrupts offset `0` on every non-zero write. Fixed upstream in Xen commit `38d07809794e` and fixed in `r44` (`mm.c:5201`), still broken in Qubes `r43`. Already tracked as `C-01` in tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` and `work/EXP-U16-ver/`. Requires opt-in `dbgp=xhci,share=yes` on Intel VMX.
2. **`X43-0041-02`** (`xen/arch/x86/mm.c:4742`, `get_mfn_from_pfn`, Qubes patch `1200`): jumps to `out:` on `INVALID_MFN` without calling `put_gfn(d, pfn)`, permanently leaking `p2m->lock` (P2M read lock) for any translated domain `d` and deadlocking subsequent P2M write locks. Present in both `r43` and `r44`. Already tracked as `C-02` in tracker `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`. Direct call is restricted to `hardware_domain` (dom0); only guest-reachable if non-default Intel GVT-g (`xengt`) is active.
3. **`X43-0041-01`** (`xen/arch/x86/mm.c:4727`, `get_mfn_from_pfn`, Qubes patch `1200`): early `return -ENOMEM` on `cmd_info.nr_pfns > 2048` (`mm.c:4727`) and `pfns == NULL` (`mm.c:4731`) skips `rcu_unlock_domain(d)` (`mm.c:4755`), leaking the domain RCU reference. Present in both `r43` and `r44`. Already tracked as `C-02`. Direct call is restricted to `hardware_domain` (dom0).
4. **`X43-0041-05`** (`xen/arch/x86/mm.c:5212`, `subpage_mmio_write_accept` and `mmio_ro_emulated_write`, Qubes patch `0301`): uses `gla` / `mmio_ro_ctxt->cr2`, which is always `~0UL` on AMD SVM (`svm.c:1617`), so `subpage_mmio_write_accept` tests bit 511 and `mmio_ro_emulated_write` rejects every HVM write with `X86EMUL_UNHANDLEABLE`, crashing the faulting HVM guest (`domain_crash` at `svm.c:1659`). Fixed upstream in `8f36bde2b2a1` and fixed in `r44`, still broken in `r43`. Already tracked in `work/EXP-U16-ver/`. Requires opt-in `dbgp=xhci,share=yes` on AMD SVM and only crashes the faulting guest.

### Defect: medium, Trigger under Qubes defaults: low

5. **`X43-0041-04`** (`xen/arch/x86/mm.c:5243`, `mmio_ro_emulated_write`, Qubes patch `0301`): omits `bytes <= 8` (`MMIO_RO_SUBPAGE_GRAN`) check expected by `subpage_mmio_write_emulate()` (`mm.c:5203-5204` `ASSERT_UNREACHABLE()`). Fixed upstream in `8dbd9966f82f` and fixed in `r44`, still missing in `r43`. Not separately tracked in tracker. Mitigated in `r43` by `.get_fpu == NULL` / `.cmpxchg == NULL` / `.blk == NULL` in both `x86_emulate_ops` tables and `!CONFIG_DEBUG` in Qubes release builds.

## Scope Note Check

`scope.tsv` marks `xen/arch/x86/mm.c` as class `G`, which is accurate. One omission in `scope.tsv`'s reachability note for `r43`: Qubes patch `0301` also exposes `subpage_mmio_write_accept`, `mmio_ro_emulated_write`, `subpage_mmio_write_emulate`, `subpage_mmio_map_page`, and `subpage_mmio_find_page` to HVM driver domains (`sys-usb`) via EPT/NPT write faults when Xen is booted with `dbgp=xhci,share=yes`.

## Model Record

- Per-step model record (from session transcript `PI_SESSION_FILE`):
  - Source audit, caller/input tracing, bug-class checklist, duplicate/r44/variant analysis, and internal deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- No patches, submitted code, public prose, PRs, issues, emails, or Matrix messages were produced or queued by this source-review lane.
