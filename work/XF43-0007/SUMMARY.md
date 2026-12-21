# Summary — XF43-0007 (`X43-0007`)

- Chunk: `X43-0007` (`xen/arch/x86/usercopy.c:1-160`, tree `r43`, class `G`, priority `G01 hypercall handlers`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0007 LEDGER.tsv` -> `OK X43-0007 rows=5`

## Counts

| Metric | Count |
|---|---:|
| functions | 5 |
| clean | 4 |
| lead | 0 |
| unreachable | 1 |
| not-built | 0 |

## Per-function overview

- `copy_to_guest_ll` (17-35, dwarf twin `copy_to_unsafe_ll`): `clean`
- `copy_from_guest_ll` (37-65, dwarf twin `copy_from_unsafe_ll`): `clean`
- `copy_to_guest_pv` (80-85): `clean`
- `clear_guest_pv` (97-116): `unreachable` (dom0-only `XEN_DOMCTL_shadow_op` / `do_paging_domctl_cont` gated by `XSM_PRIV`, boot-only `libelf-loader.c`, and unbuilt `CONFIG_COVERAGE=n`; code itself is sound)
- `copy_from_guest_pv` (132-140): `clean`

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

## Scope note check (`scope.tsv`)

- `scope.tsv` class `G` for `xen/arch/x86/usercopy.c` is accurate because PV64 stub domains reach `copy_to_guest_ll`, `copy_from_guest_ll`, `copy_to_guest_pv`, and `copy_from_guest_pv` through PV hypercalls and PV traps/emulation.
- Refinements: HVM and PVH qubes do not reach `usercopy.c` (they use `copy_*_user_hvm`); `clear_guest_pv` is unreachable by attackers under Qubes defaults (dom0/boot only); `copy_to_unsafe_ll` and `copy_from_unsafe_ll` have no runtime callers in `r43`.
- Upstream comparison: `xen/arch/x86/usercopy.c` is absent from `r44` only because commit `7370966d1c` moved/split it into `xen/arch/x86/lib/copy-guest.c` and `xen/arch/x86/lib/copy-unsafe.c` (with `729953c4f3` switching `asm volatile` to `asm_inline volatile`).

## Model record (from session transcript)

- Source review, caller/reachability tracing, 12-item bug-class checklist, upstream comparison, and verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant messages in `PI_SESSION_FILE`, no fallback model invoked).
- No fix code or public prose was written or queued.
