# Summary — XF44-0174 (`X44-0174`, `xen/include/xsm/xsm.h:1-775`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions in chunk | 92 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 1 |
| `not-built` | 91 |

- `unreachable` (1): `xsm_multiboot_init` (`xen/include/xsm/xsm.h:755-758`, the only `built=yes` function in `xsm.h`; boot-only no-op returning `0` from `__start_xen()` at `xen/arch/x86/setup.c:1966`).
- `not-built` (91): 89 functions inside `#ifdef CONFIG_XSM` (`xsm.h:192`, excluded because `# CONFIG_XSM is not set` in Qubes `r44/xen/.config`; subsets are also excluded by `CONFIG_MEM_PAGING=n`, `CONFIG_MEM_SHARING=n`, and `CONFIG_ARGO=n`) plus 2 device-tree stubs (`xsm_dt_init`, `has_xsm_magic` at `xsm.h:761-771`, excluded because `CONFIG_HAS_DEVICE_TREE_DISCOVERY` is unset on x86).

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0
- Total leads: 0 (`FINDINGS.md`: No leads).

## `scope.tsv` Reachability Check

`scope.tsv` assigns `xen/include/xsm/xsm.h` class `G`. In `r44`, the active XSM hooks come from `#include <xsm/dummy.h>` (`xsm.h:751`, chunk `X44-0173`), while 91 of 92 functions in `xsm.h` are not built and the sole built function (`xsm_multiboot_init`) runs only once during early x86 boot in `__start_xen()`. Effective class for compiled code in `xsm.h` itself is `BOOT`, not `G`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0174 LEDGER.tsv`: `OK X44-0174 rows=92` (exit 0).
- `LEDGER.times`: 92 entries in source order recorded progressively during review (`2026-12-21T03:32:40Z` to `2026-12-21T03:37:28Z`).

## Model Record

From this session's transcript (`PI_SESSION_FILE`):
- Source review, caller/config tracing, bug-class audit, ledger and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Refusal fallbacks triggered: none.
- No code patches, PR texts, issues, comments, or mails were generated (source review only, 0 leads).
