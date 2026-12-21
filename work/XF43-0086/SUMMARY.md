# Summary for XF43-0086 (`X43-0086`)

- **Chunk:** `X43-0086` (`r43`, `xen/arch/x86/acpi/cpufreq/cpufreq.c:1-690`, 690 lines)
- **Setup class:** `D0` -> **Verified class:** `D0` (**0 class changes**; 0 functions moved to `G`)
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0086 LEDGER.tsv` -> `OK X43-0086 rows=22`

## Counts

| Metric | Count |
|---|---:|
| Total functions | 22 |
| `built=yes` | 22 |
| `unreachable` (17 dom0-only, 2 boot-only) | 19 |
| `lead` (all `code-note`, 0 security) | 3 |
| `clean` | 0 |
| `not-built` | 0 |
| Class changes | 0 |

## Leads (`code-note` only, 0 security leads)

1. **`X43-0086-01` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:457`, `acpi_cpufreq_verify`):** Out-of-bounds heap read on `perf->states[perf->platform_limit]` when dom0 or firmware supplies `platform_limit >= state_count`, because `set_px_pminfo()` persists `platform_limit` before validating it (`defect: medium`, `trigger under Qubes defaults: low`). Still unfixed in `r44` and upstream Xen `119f9b8f47` (previously logged for `r44` as `X44-0261-01`).
2. **`X43-0086-02` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:67`, `extract_io`):** Uninitialized `xmalloc_array` heap memory read and wrong-index mapping on `data->freq_table[i].frequency` when `acpi_cpufreq_cpu_init()` skips duplicate or non-decreasing `_PSS` entries (`valid_states < perf->state_count`) (`defect: medium`, `trigger under Qubes defaults: low`). Still unfixed in `r44` and upstream Xen `119f9b8f47` (previously logged for `r44` as `X44-0261-02`).
3. **`X43-0086-03` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:597`, `acpi_cpufreq_cpu_init`):** Premature publication of `cpufreq_drv_data[cpu]` (line 504) and free-before-NULL cleanup on `err_freqfree`/`err_unreg` (lines 597-599) expose a NULL pointer dereference and heap use-after-free window against concurrent dom0 `XEN_SYSCTL_pm_op` calls (`sysctl_lock` vs `xenpf_lock`) (`defect: medium`, `trigger under Qubes defaults: low`). Specific to `r43`; eliminated for `cpufreq_drv_data[]` in `r44`/upstream by commit `887cccf03e`.

## Non-memory-safety observations (not reported as leads)

- `do_drv_read()` / `do_drv_write()` pass dom0-supplied `perf->control_register.bit_width` unchecked into `acpi_os_read_port()` / `acpi_os_write_port()` (`xen/drivers/acpi/osl.c:138,153`), which calls `BUG()` if `bit_width > 32` on `SYSTEM_IO_CAPABLE`. Dom0/firmware-only and not a memory-safety bug.
- Under Qubes 4.3 patch `1016-cpufreq-enable-HWP-by-default.patch` (`xen/drivers/cpufreq/cpufreq.c:67-69`), `cpufreq_xen_cnt = 1`, so `cpufreq_driver_init()` tries only `CPUFREQ_hwp` on Intel unless `cpufreq=xen` or `cpufreq=hwp;xen` is passed on the Xen command line (previously noted in `EXP-U71/notes/note-cpufreq-1016.md`).

## Model record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0086--/2026-12-21T07-05-07-975Z_01a2976b-1887-7292-8bc6-fef5f15b2f2d.jsonl`
- Finding, class verification, source review, duplicate checks, ledger verification, and deliverable writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages, no refusal fallback).
