# Summary — XF43-0069 (Chunk X43-0069)

- **Chunk:** `X43-0069` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | class `G` (`G11 dom0 tools`) | `tools/libs/light/libxl_dm.c:1-1167`

## Verdict Counts

| Category | Count |
|---|---:|
| Functions | 22 |
| clean | 20 |
| lead | 0 |
| unreachable | 2 |
| not-built | 0 |

Unreachable functions (2): `libxl__build_device_model_args_old` (`qemu-xen-traditional`, unused under Qubes OS 4.3 defaults) and `dm_spice_options` (SPICE disabled under Qubes OS 4.3 defaults; Qubes uses `qubes-gui`).

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No leads were found.

## Reachability Note Check (`scope.tsv`)

`scope.tsv` marks `tools/libs/light/libxl_dm.c` class `G` because the file reads xenstore nodes written by guests, stub domains, or driver domains, as well as QMP replies. Those reads live in later chunks (`tools/libs/light/libxl_dm.c:1168-3883`, e.g., `libxl__xs_read*` at lines 2174, 3016, 3568, 3844, 3850). Chunk `X43-0069` (`lines 1-1167`) contains zero xenstore reads, zero QMP reads, and zero untrusted guest/stubdom/driver-domain inputs; all 22 functions are dom0-only helpers operating on trusted dom0 configuration, dom0 `/etc/passwd`, dom0 environment variables, or Xen host ACPI/IOMMU firmware RDM tables.

## Verification

- `ledger_check.py X43-0069 LEDGER.tsv`: `OK X43-0069 rows=22`
- `LEDGER.times`: 22 strictly monotonic UTC timestamps recorded in source order, one per function as reviewed.
- XSA history checked for all 6 file XSAs (`XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443`) against lines 1-1167 and compared against tree `r44`.

## Model Record (from session transcript)

- Source review, caller/input tracing, XSA history verification, bug-class checklist, ledger, and notes: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`; all assistant messages in session transcript, no fallback models).
