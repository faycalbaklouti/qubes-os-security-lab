# Summary - Lane XF44-0188 (Chunk X44-0188)

Chunk: `X44-0188` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` (file-level) | File: `xen/arch/x86/time.c:2931-3075` (145 lines)

## Counts

- functions: 3
- clean: 0
- lead: 0
- unreachable: 3 (`tsc_set_info`, `dump_softtsc`, `setup_dump_softtsc`)
- not-built: 0

## Leads by confidence

- high: 0
- medium: 0
- low: 0
- total: 0

## Reachability and `scope.tsv` check

`scope.tsv` classifies `xen/arch/x86/time.c` as class `G` because other functions in the file run on guest exit and hypercall paths. Within chunk `X44-0188` (`2931-3075`), all three functions are unreachable by an untrusted HVM/PVH qube, PV64 stub domain, or driver domain under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_MEM_SHARING` unset):

- `tsc_set_info` (`2940-3011`): dom0-only (`XSM_PRIV` -> `is_control_domain()` on `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_settscinfo`); `mem_sharing.c:copy_tsc` is not compiled.
- `dump_softtsc` (`3014-3058`): dom0/host-only debug keyhandler `'s'` (`XSM_PRIV` on `XEN_SYSCTL_debug_keys`, host serial console `__serial_rx`, or `crash-debug-*` parameters).
- `setup_dump_softtsc` (`3060-3064`): boot-only `__init` initcall freed after boot.

## Cross-tree and upstream check

- `r43` (`xen/arch/x86/time.c:2798-2942`): functionally equivalent (differs only in the removed `at_tsc` argument to `hvm_set_tsc_offset` and `max_cstate` -> `max_usable_cstate`).
- Upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`): identical to `r44` (latest commit touching `tsc_set_info` is `b70825ee3a`).
- Tracker `/srv/qubes-lab/tracker`: no prior findings for these three functions; earlier xenwave chunks (`XF44-0035`, `XF44-0059`) likewise recorded `tsc_set_info`'s HVM callees as `unreachable`.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0188 /srv/lanes/XF44-0188/LEDGER.tsv` -> `OK X44-0188 rows=3` (exit 0).
- `LEDGER.times` records incremental UTC timestamps for each function in source order.

## Model record (from session transcript)

- Finding, source review, caller/XSM tracing, bug-class checklist, `r43`/upstream/tracker checks, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Refusal fallbacks used: none (all assistant turns ran on `ai-gateway/gemini/gemini-4-neon`).
