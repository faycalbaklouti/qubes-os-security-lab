# Summary — XF44-0300 (Chunk X44-0300)

## Scope

- Chunk: `X44-0300` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `D0`, 1,493 lines, 23 functions)
- Files:
  - `xen/drivers/acpi/hwregs.c:1-689` (7 functions)
  - `xen/drivers/acpi/pm-op.c:1-426` (9 functions)
  - `xen/drivers/acpi/pmstat.c:1-341` (6 functions)
  - `xen/drivers/acpi/reboot.c:1-37` (1 function)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 23 |
| `unreachable` | 20 |
| `lead` (all dom0-only `code-note`) | 3 |
| `clean` | 0 |
| `not-built` | 0 |
| Guest-reachable security leads | 0 |
| Class changes (`D0` -> other) | 0 |

## Leads

All 23 functions remain class `D0` under Qubes OS defaults (`!CONFIG_XSM`, `xsm_sysctl(XSM_PRIV)` / `xsm_platform_op(XSM_PRIV)` enforce `is_control_domain`, plus hardware idle/firmware/dom0-shutdown paths). No guest, stub domain, or driver domain can reach them or supply controlled inputs. Three dom0-only memory-safety / concurrency bugs are recorded in `FINDINGS.md` as `code-note` leads:

| Lead ID | Location | Classification | Defect | Trigger under Qubes defaults | Confidence | Summary |
|---|---|---|---|---|---|---|
| `X44-0300-01` | `xen/drivers/acpi/pm-op.c:370` | `code-note` | high | low | high | Missing CPU hotplug and policy synchronization in `do_pm_op()` causes `cpufreq_policy` UAF on concurrent CPU offline (`cpufreq_del_cpu`) and TOCTOU `data[i++]` heap overflow in `get_cpufreq_para()` (`:132`) |
| `X44-0300-02` | `xen/drivers/acpi/pmstat.c:105` | `code-note` | medium | low | high | Unconditional `spin_lock_init(cpufreq_statistic_lock)` in `cpufreq_statistic_init()` overwrites a live held ticket spinlock, breaking exclusion around `pxpt` teardown and deadlocking subsequent lockers |
| `X44-0300-03` | `xen/drivers/acpi/pmstat.c:89` | `code-note` | high | low | high | `cpufreq_statistic_update()` and `cpufreq_residency_update()` index `pxpt->u.pt[]` and `pxpt->u.trans_pt[]` without `state_count` bounds checks, causing heap OOB writes via `powernow` hardware P-state IDs (`control & 0x7`) or shared-`_PSD` `state_count` mismatches |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0300 LEDGER.tsv`: `OK X44-0300 rows=23` (exit 0).
- `FINDINGS.md` `## LEAD` headers verified against `wave_status.py` regex `^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`.
- Duplicate search completed against newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`), `/srv/lanes/xenwave/xsa-history.tsv`, and `/srv/qubes-lab/tracker`.
- Skills loaded: `clear-human-communication`, `qubes-description-quality`, `qubes-code-quality` (`2026-12-21T06:48:50Z`).

## Models used (from session transcript)

Verified from `PI_SESSION_FILE` (`/root/.omo/agent/sessions/--srv-lanes-XF44-0300--/2026-12-21T06-47-59-374Z_01a2975b-668e-7cd9-81fe-324701a20375.jsonl`):

| Step | Model |
|---|---|
| Class check, source audit, and caller/invariant tracing | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Duplicate search, upstream/r43 comparison, and variant queries | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Internal lane artifacts (`LEDGER.tsv`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |

No refusal fallback model was invoked during this session. No submitted code or user-facing public prose was written.
