# XF44-0279 Summary (`X44-0279`: `xen/arch/x86/i8259.c:1-434`)

## Counts

- **Chunk:** `X44-0279` (`r44`, initial class `D0`, `xen/arch/x86/i8259.c:1-434`)
- **Total functions:** 20 (all `built=yes`)
- **Verdicts:**
  - `clean`: 6 (`startup_8259A_irq`, `end_8259A_irq`, `_disable_8259A_irq`, `disable_8259A_irq`, `enable_8259A_irq`, `i8259A_irq_pending`)
  - `lead`: 0
  - `unreachable`: 14 (4 hardware-only `do_IRQ` handlers, 5 dom0-only ACPI S3 / boot functions, 5 boot-only `__init` functions)
  - `not-built`: 0
- **Class changes (`D0 -> G`):** 6 (see `CLASS.md`)
- **Leads:** 0 (`high`: 0, `medium`: 0, `low`: 0; `code-note`: 0)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0279 LEDGER.tsv` -> `OK X44-0279 rows=20` (exit 0)

## Cross-tree & History Checks

- `r44` vs newest upstream (`aws:/srv/qubes-lab/repos/xen/xen/arch/x86/i8259.c`): byte-identical.
- `r44` vs `r43`: 3 lines differ (`<io_ports.h>`/`<irq_vectors.h>` -> `<asm/io-ports.h>`/`<asm/irq-vectors.h>`, and `boot_cpu_data.x86_vendor` -> `boot_cpu_data.vendor` in `init_IRQ`).
- `xsa-history.tsv`: no XSAs (`-`) for `xen/arch/x86/i8259.c`.

## Model Disclosure (from session transcript)

- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`), all assistant turns in this session transcript (no refusal fallback occurred).
- **Steps performed by `ai-gateway/gemini/gemini-4-neon` (`xhigh`):** source reading, caller/reachability class check, full 20-function audit and bug-class checklist (a–l), `LEDGER.tsv` / `LEDGER.times` generation and `ledger_check.py` validation, and writing `CLASS.md`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `STATUS`.

## Hosts

- `aws2` (`qubes-lab-aws2`, `boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): source inspection, `xenidx.py`, `ledger_check.py`.
- `aws` (`boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): upstream diff/git-log check and final deliverable storage under `/srv/qubes-lab/runs/completion-20261212/XF44-0279/`.
