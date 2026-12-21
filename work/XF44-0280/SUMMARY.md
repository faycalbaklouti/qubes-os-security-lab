# Summary — XF44-0280

- **Chunk**: `X44-0280` | tree `r44` | setup class `D0` | 191 lines | 7 functions
- **Files**:
  - `xen/arch/x86/include/asm/monitor.h:1-138` (6 functions)
  - `xen/arch/x86/include/asm/vm_event.h:1-53` (1 function)

## Counts

- **Functions reviewed**: 7
  - `clean`: 1 (`vm_event_is_enabled`)
  - `lead`: 1 (`arch_monitor_domctl_op` — `code-note`, not security)
  - `unreachable`: 2 (`arch_monitor_allow_userspace`, `arch_monitor_get_capabilities`)
  - `not-built`: 3 (`arch_monitor_init_domain`, `arch_monitor_cleanup_domain`, `monitored_msr`)
- **Leads**: 1 total
  - Security leads: 0
  - Code-note leads (dom0-only memory safety): 1 (`X44-0280-01`, `xen/arch/x86/include/asm/monitor.h:54`, confidence `high`, `defect: medium`, `trigger under Qubes defaults: low`)
- **Class changes**: 0 (all 7 functions remain `D0`; `vm_event_is_enabled()` executes on 27 HVM/PVH VM-exit call sites but takes no guest-controlled data and immediately returns `false` under Qubes defaults, matching `scope.tsv`, `README.md`, and `CHANGES.md`)

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0280 LEDGER.tsv`: `OK X44-0280 rows=7`
- Cross-checked `r43` (`trees/r43`), newest upstream (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`), `xsa-history.tsv`, and `/srv/qubes-lab/tracker`.

## Model disclosure

- Transcript verified (`PI_SESSION_FILE`): all analysis, class checks, duplicate searches, and deliverable writing were performed by **`ai-gateway/gemini/gemini-4-neon`** (reasoning level `xhigh`; no refusal fallbacks or subagents used).
