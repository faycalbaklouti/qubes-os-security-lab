# Summary - XF44-0310

## Scope

- Chunk: `X44-0310`
- Tree: `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1)
- Files and spans:
  - `xen/drivers/vpci/cap.c:1-421` (9 functions, all `built=yes`, `qubes_patches=-`)
  - `xen/drivers/vpci/header.c:1-944` (14 functions, all `built=yes`, `qubes_patches=-`)
- Upstream comparison (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`):
  - `xen/drivers/vpci/cap.c` is identical to `r44`.
  - `xen/drivers/vpci/header.c` differs from `r44` only in commit `b19c512d19` (MISRA R10.1 printk formatting in `bar_write`/`guest_mem_bar_write`). All 5 `code-note` defects remain unfixed in upstream HEAD.
- `r43` comparison (`trees/r43`):
  - `xen/drivers/vpci/cap.c` does not exist in `r43`; Leads `X44-0310-01` and `X44-0310-02` are r44-only (Lead 01 is a regression from `r43` where `vpci_deassign_device` freed `vpci->msix`/`vpci->msi` unconditionally).
  - Leads `X44-0310-03`, `X44-0310-04`, and `X44-0310-05` in `xen/drivers/vpci/header.c` are present in both `r43` and `r44`.
- Initial class: `D0`
- Final class: `D0` (`0` class changes; `emulation_flags_ok` in `xen/arch/x86/domain.c:753-813` restricts `X86_EMU_VPCI` exclusively to PVH hardware domain, `CONFIG_HAS_VPCI_GUEST_SUPPORT` is unset, and Qubes OS runs PV dom0 so `has_vpci(d)` is `false` for all domains under Qubes defaults; see `CLASS.md`).

## Counts

- Total functions: `23` (`9` in `cap.c`, `14` in `header.c`)
- `clean`: `0`
- `lead`: `4` (`vpci_cleanup_capabilities`, `vpci_reinit_ext_capabilities`, `vpci_process_pending`, `modify_bars` — covering `5` distinct `code-note` memory-safety defects; `vpci_process_pending` contains `2` distinct leads)
- `unreachable`: `19` (`18` PVH-dom0-only `D0`, `1` PVH-dom0 boot-only `apply_map`)
- `not-built`: `0`
- Leads filed: `5` (`0` security, `5` `code-note`)
- Class changes: `0`

## Leads

| ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0310-01` | `xen/drivers/vpci/cap.c:380` | `code-note` | `high` | `low` | `vpci_cleanup_capabilities` gates legacy capability cleanup on live `pci_find_cap_offset()`, skipping `cleanup_msix` on hot-unplugged/`0xff` devices and leaving `vpci->msix` linked on `d->arch.hvm.msix_tables` with dangling `msix->pdev` (UAF/NULL-deref in `msix_find`). |
| `X44-0310-02` | `xen/drivers/vpci/cap.c:392` | `code-note` | `medium` | `low` | `vpci_reinit_ext_capabilities` mutates `pdev->vpci` holding only `pcidevs_lock()` (no `d->pci_lock`), racing with `PHYSDEVOP_pci_device_reset` (`xen/drivers/pci/physdev.c:105-113`) which drops `pcidevs_lock()` and frees `pdev->vpci` via `vpci_deassign_device` (UAF/NULL-deref). |
| `X44-0310-03` | `xen/drivers/vpci/header.c:188` | `code-note` | `high` | `low` | `vpci_process_pending` dereferences raw `v->vpci.pdev` (`pdev->vpci`, `pdev->domain`) after `pci_remove_device()` -> `free_pdev()` frees `pdev` without clearing `v->vpci.pdev` on domain vCPUs (UAF). |
| `X44-0310-04` | `xen/drivers/vpci/header.c:228` | `code-note` | `high` | `low` | `vpci_process_pending` holds only shared `read_lock(&v->domain->pci_lock)` and calls unlocked `rangeset_purge()` on error, racing with concurrent `vpci_process_pending()` on another vCPU for the same device (heap double-free / UAF in `struct rangeset`). |
| `X44-0310-05` | `xen/drivers/vpci/header.c:388` | `code-note` | `medium` | `low` | `bar_write()` stores unaligned 64-bit BAR addresses without `~(bar->size - 1)` masking and `modify_bars()` computes `bar->guest_addr + bar->size - 1` without wrap check, passing `start_guest > end_guest` into `rangeset_remove_range()` and causing a NULL-pointer dereference at `xen/common/rangeset.c:242` in release builds. |

## Non-memory-safety notes

- `XSA-492` (`6bb83b1aa01b`) in `xen/drivers/vpci/header.c:71` (`map_range`): verified split of `xsm_iomem_mapping_vpci(XSM_HOOK, ...)`; complete and does not alter x86 reachability.
- `modify_bars()` error paths (`header.c:365-492`) return without purging earlier `bar->mem` rangesets (known upstream xen-devel topic `[PATCH v2 4/4] vpci/header: empty the BAR range sets when modify_bars() fails`; non-memory-safety in release builds).
- `apply_map()` (`header.c:251-285`, `__init`) does not break on non-zero `rc < 0`, potentially overwriting `rc` on a subsequent BAR (boot-only, non-memory-safety).

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0310 LEDGER.tsv`: `OK X44-0310 rows=23` (exit code 0)

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0310--/2026-12-21T06-59-14-430Z_01a29765-b37e-7bad-962d-37ea6136c424.jsonl`):

- Reachability class check, line-by-line review of `cap.c` and `header.c`, upstream/r43/XSA/tracker duplicate verification, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), every assistant message; no refusal fallbacks occurred.
