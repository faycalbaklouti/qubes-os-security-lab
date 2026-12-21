# XF44-0148 Summary (`X44-0148` — `xen/arch/x86/msi.c:1444-1527`)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 2 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 2 |
| `not-built` | 0 |

## Functions Audited

1. `dump_msi` (`xen/arch/x86/msi.c:1445-1520`, `built=yes`) — `unreachable`: debug keyhandler `'M'` (`key_table['M']`, `irq_callback = 0`, `diagnostic = 1`) invoked only via `handle_keypress` / `run_all_nonirq_keyhandlers` from `dom0`-only `XEN_SYSCTL_debug_keys` (gated by `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain` under Qubes `# CONFIG_XSM is not set`), physical hypervisor serial/PV console RX (`__serial_rx`), or non-default `crash-debug-*` crash actions. Its internal IRQ/MSI walk is also locked under `desc->lock`, yields via `process_pending_softirqs()` every 32 IRQs, reads cached `entry->msg` fields (`XSA-337`), and checks `!entry->dev` and `msix_memory_decoded` in `msi_get_mask_bit`.
2. `msi_setup_keyhandler` (`xen/arch/x86/msi.c:1522-1526`, `built=yes`) — `unreachable`: `__init` initcall (`__initcall(msi_setup_keyhandler)` at `:1527`) invoked once at hypervisor boot from `__start_xen` -> `do_initcalls()` before `dom0` or any guest domain is created, after which `.init.text` is freed and `key_table` (`__ro_after_init`) is write-protected.

## `scope.tsv` Reachability Note Check

- `scope.tsv:1149` marks `xen/arch/x86/msi.c` as class `G` because earlier functions in `xen/arch/x86/msi.c` implement PCI passthrough MSI/MSI-X setup, config-space write interception, and guest masking reachable from `sys-net`/`sys-usb` qubes and their stub domains. For the trailing 84 lines in chunk `X44-0148` (`1444-1527`), both functions are `D0` debug-key / `BOOT` initcall code (`xen/common/keyhandler.c` is class `D0` in `scope.tsv:1403`) and cannot be reached by any HVM/PVH qube, stub domain, or driver domain under Qubes OS defaults.
- Both functions are byte-identical in `r43` (`xen/arch/x86/msi.c:1462-1545`), `r44` (`xen/arch/x86/msi.c:1444-1527`), and upstream `QubesOS/xen` `dev-qubes`.

## Leads by Confidence

- None (`0` leads).

## Model Record (from session transcript)

- Source review, caller/XSM/locking verification, bug-class checklist, duplicate and `r43`/`dev-qubes` comparison, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `NOTES.md`, `STATUS`): `ai-gateway/gemini/gemini-4-carbon` (configured lane model `ai-gateway/gemini/gemini-4-neon` failed before the first completed turn and appears once in the session transcript as the initial failed attempt before automatic retry fallback to `ai-gateway/gemini/gemini-4-carbon`).
- No submitted patches, commit messages, public prose, or queue items were produced.
