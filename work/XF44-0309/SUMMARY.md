# Summary - XF44-0309

## Scope

- Chunk: `X44-0309`
- Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1)
- File and span: `xen/drivers/pci/physdev.c:1-141` (141 lines, 1 function: `pci_physdev_op`, lines 11-131, `built=yes`, `qubes_patches=-`)
- `r43` and upstream comparison:
  - `r43` (`xen/drivers/pci/physdev.c:1-86`, `pci_physdev_op` lines 10-76) does not include `PHYSDEVOP_pci_device_reset` (added after 4.19 in commit `9a2d7b5bb6`) or `arch_pci_device_physdevop()` (added in `d5b6d4bc19`, always `true` on x86).
  - Upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`) differs from `r44` only at line 117 (commit `2b434157fb`, MISRA 2.1 `BUILD_ERROR` on the unreachable `default:` case). The missing `!pdev->domain` check at lines 98/105 remains unfixed in upstream HEAD.
- Initial class: `D0`
- Final class: `G` (`1` class change: `pci_physdev_op` is directly reached by PV64 stub domains via `do_physdev_op()` before XSM checks; see `CLASS.md`)

## Counts

- Total functions: `1`
- `clean`: `0`
- `lead`: `1` (`pci_physdev_op`: `code-note`, dom0-only NULL pointer dereference in `PHYSDEVOP_pci_device_reset`, not a guest-reachable security issue)
- `unreachable`: `0`
- `not-built`: `0`
- Leads filed: `1` (`0` security, `1` `code-note`)
- Class changes: `1` (`pci_physdev_op`: `D0` -> `G`)

## Leads

| ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0309-01` | `xen/drivers/pci/physdev.c:105` | `code-note` | `medium` | `low` | `pci_physdev_op(PHYSDEVOP_pci_device_reset)` checks `if ( !pdev )` after `pci_get_pdev(NULL, sbdf)` but omits `!pdev->domain`, dereferencing `NULL->pci_lock` in `write_lock(&pdev->domain->pci_lock)` when a `struct pci_dev` remains on `pseg->alldevs_list` with `pdev->domain == NULL`. |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0309 LEDGER.tsv`: `OK X44-0309 rows=1` (exit code 0)

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0309--/2026-12-21T06-59-10-743Z_01a29765-a517-7817-9a9f-176c2ef79a35.jsonl`):

- Review, class check, checklist verification, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), every assistant message; no refusal fallbacks occurred.
