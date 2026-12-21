# Summary — XF44-0068 (Chunk X44-0068)

- **Chunk:** `X44-0068` | tree `r44` | class `G` | `xen/arch/x86/include/asm/hvm/vlapic.h:1-141`
- **Ledger check:** `OK X44-0068 rows=2` (`python3 /srv/lanes/xenwave/ledger_check.py X44-0068 LEDGER.tsv`)

## Counts

| Metric | Count |
|---|---:|
| Functions | 2 |
| Clean | 2 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

## Scope and tree notes

- `scope.tsv` class `G` and reachability note are accurate under Qubes OS defaults: every HVM and PVH qube (including driver domains such as `sys-net`/`sys-usb`) reaches both `vlapic_get_reg` and `vlapic_set_reg`, whereas PV64 stub domains do not (`!has_vlapic(d)`), and nested virtualisation and vPMU are off by default.
- `r44` `vlapic.h` matches upstream `dev-qubes` (`aws:/srv/qubes-lab/repos/xen`) verbatim and differs from `r43` only by adding `#include <public/hvm/save.h>` and dropping `spinlock_t esr_lock` from `struct vlapic`.

## Model record

- **Transcript model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), no refusal fallback.
- **Steps performed by `ai-gateway/gemini/gemini-4-neon`:** metadata inspection, source-order review of `vlapic_get_reg` and `vlapic_set_reg` (`LEDGER.tsv`, `LEDGER.times`), caller tracing and whole-chunk bug-class audit (`CHECKLIST.md`), XSA/tree comparison (`FINDINGS.md`), ledger verification (`ledger_check.py`), and lane summary (`SUMMARY.md`).
