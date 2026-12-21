# Summary — Chunk X44-0012 (`xen/arch/x86/pv/hypercall.c:1-206`, tree `r44`)

## Counts

- Total functions: 6
- `clean`: 4 (`_pv_hypercall`, `pv_do_multicall_call`, `pv_ring3_init_hypercall_page`, `pv_hypercall`)
- `lead`: 0
- `unreachable`: 0
- `not-built`: 2 (`pv_ring1_init_hypercall_page`, `do_entry_int82` — excluded by `#ifdef CONFIG_PV32`, as `# CONFIG_PV32 is not set` in `r44/xen/.config`)

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No leads were found.

## Verification of `scope.tsv` class and reachability note

- Class `G` in `scope.tsv` is **accurate** under Qubes OS defaults: HVM qubes (`sys-net`, `sys-usb`, and other HVM domains) run PV64 Linux stub domains (`is_pv_64bit_domain(d)`), so a compromised stub domain reaches the 4 built functions in `xen/arch/x86/pv/hypercall.c` via `SYSCALL` (`lstar_enter` / FRED `entry_from_pv`), `HYPERVISOR_multicall` (`do_multicall` -> `arch_do_multicall_call` -> `pv_do_multicall_call`), and `WRMSR 0x40000000` (`guest_wrmsr_xen` -> `init_hypercall_page` -> `pv_ring3_init_hypercall_page`). PVH and HVM guests themselves do not enter `xen/arch/x86/pv/hypercall.c` (they use `xen/arch/x86/hvm/hypercall.c`).
- Note on the `scope.tsv` reachability text: `scope.tsv` lists a shared hypercall-directory summary (`hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers`). In `xen/arch/x86/pv/hypercall.c` specifically, only PV64 hypercall entry/dispatch, PV64 multicall subcall dispatch, and PV64 hypercall-page stub initialization live here; the individual hypercall handlers and guest-memory copy helpers live in other files (dispatched via `call_handlers_pv64`), and the PV32 functions (`pv_ring1_init_hypercall_page`, `do_entry_int82`) are not built.

## Ledger gate

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0012 LEDGER.tsv`: `OK X44-0012 rows=6` (exit 0).
- `LEDGER.times` records incremental UTC timestamps for each function in source order.

## Model record

Recorded from the session transcript (`PI_SESSION_FILE`):

- Source review, caller/input tracing, bug-class pass (a–l), `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
