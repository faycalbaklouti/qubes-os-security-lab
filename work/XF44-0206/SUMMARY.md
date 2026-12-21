# XF44-0206 Summary

## Chunk

- Chunk ID: `X44-0206` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)
- Class: `G` (priority `G10 other guest-reachable core code`)
- Files (8 headers, 1,406 lines):
  - `xen/include/xen/nodemask.h:1-290`
  - `xen/include/xen/nospec.h:1-99`
  - `xen/include/xen/notifier.h:1-71`
  - `xen/include/xen/numa.h:1-155`
  - `xen/include/xen/param.h:1-199`
  - `xen/include/xen/pdx.h:1-339`
  - `xen/include/xen/pv_console.h:1-33`
  - `xen/include/xen/radix-tree.h:1-220`

## Counts

- Functions reviewed: 55
- `clean`: 23
- `lead`: 0
- `unreachable`: 13
- `not-built`: 19

Per-file breakdown:

| File | Functions | Clean | Lead | Unreachable | Not-built |
|---|---:|---:|---:|---:|---:|
| `xen/include/xen/nodemask.h` | 21 | 9 | 0 | 7 | 5 |
| `xen/include/xen/nospec.h` | 3 | 2 | 0 | 0 | 1 |
| `xen/include/xen/notifier.h` | 2 | 0 | 0 | 2 | 0 |
| `xen/include/xen/numa.h` | 3 | 1 | 0 | 0 | 2 |
| `xen/include/xen/param.h` | 1 | 0 | 0 | 1 | 0 |
| `xen/include/xen/pdx.h` | 12 | 4 | 0 | 0 | 8 |
| `xen/include/xen/pv_console.h` | 5 | 1 | 0 | 3 | 1 |
| `xen/include/xen/radix-tree.h` | 8 | 6 | 0 | 0 | 2 |
| **Total** | **55** | **23** | **0** | **13** | **19** |

## Leads by confidence

None (0 leads).

## `scope.tsv` notes

- `xen/include/xen/notifier.h` (marked `G` in `scope.tsv`) is strictly `D0`/`BOOT` (physical CPU hotplug/boot/S3 callbacks only).
- `xen/include/xen/param.h` (marked `G` in `scope.tsv`) is strictly `BOOT` (`no_config_param` only compiled into `__init` `parse_pv()`).
- `xen/include/xen/pv_console.h` (marked `G` in `scope.tsv`) compiles only empty no-op stubs under `!CONFIG_XEN_GUEST` (only `pv_console_puts` sits on a guest-reachable path).

## Gate check

`python3 /srv/lanes/xenwave/ledger_check.py X44-0206 LEDGER.tsv` -> `OK X44-0206 rows=55`.

## Models used

- Source review, caller/input tracing, bug-class sweep, tree comparison, and ledger/report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
