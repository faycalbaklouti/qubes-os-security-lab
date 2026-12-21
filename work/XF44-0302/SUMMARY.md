# Summary - XF44-0302

## Scope

- Chunk: `X44-0302`
- Tree: `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` `9b0525df4bcc`)
- File and span: `xen/drivers/char/ehci-dbgp.c:1486-1598` (113 lines, 2 functions: `ehci_dbgp_init` and `dbgp_op`, both `built=yes`, `qubes_patches=-`)
- `r43` and upstream comparison: `ehci_dbgp_init()` and `dbgp_op()` are byte-identical in `r43` (`xen/drivers/char/ehci-dbgp.c:1480-1590`) and `r44` (`1488-1598`). Upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`) differs only by commit `e457520245` converting `pci_device_detect(0, bus, slot, func)` to `pci_device_detect(PCI_SBDF(0, bus, slot, func))` at line 1523; `dbgp_op()` is identical.
- Initial class: `D0`
- Final class: `D0` (`0` class changes)

## Counts

- Total functions: `2`
- `clean`: `0`
- `lead`: `1` (`code-note`, dom0 only, not security)
- `unreachable`: `1` (`ehci_dbgp_init`, boot only `__init`)
- `not-built`: `0`
- Leads filed: `1` (`0` security, `1` `code-note`)
- Class changes: `0`

## Leads

| ID | Location | Kind | Defect | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0302-01` | `xen/drivers/char/ehci-dbgp.c:1568` | `code-note` | `medium` | `low` | Unlocked TOCTOU on `ehci_dbgp.ehci_debug` in `dbgp_op()` races with `ehci_dbgp_check_release()` clearing `ehci_debug = NULL` (`ehci-dbgp.c:1405`), causing a ring-0 NULL pointer dereference in `readl(&dbgp->ehci_debug->control)`. |

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0302 LEDGER.tsv`: `OK X44-0302 rows=2` (exit code 0)

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0302--/2026-12-21T06-53-25-402Z_01a29760-601a-7f64-a587-02c0a81581e6.jsonl`):

- Discovery, caller/config tracing, and class check: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Per-function source audit and memory-safety analysis: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Upstream, `r43`, XSA, tracker duplicate, and variant checks: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Ledger, deliverable writing, and `ledger_check.py` verification: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal fallbacks: none
