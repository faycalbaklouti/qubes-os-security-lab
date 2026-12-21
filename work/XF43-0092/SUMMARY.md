# Summary for XF43-0092 (chunk X43-0092)

Chunk: `X43-0092` | tree `r43` | class `D0` | `xen/drivers/char/ns16550.c:1-1489` | 1489 lines | 29 functions.

## Counts

- Functions reviewed: 29 / 29
- Ledger verdicts: `unreachable` = 25, `lead` = 3 (`ns16550_init_postirq`, `ns16550_resume`, `ns16550_irq`), `not-built` = 1 (`ns16550_vuart_info`), `clean` = 0
- Class changes: 0 (chunk stays `D0`; no function is reachable by an untrusted guest, stub domain, or driver domain under Qubes OS defaults)
- Distinct leads in `FINDINGS.md`: 2 (both `code-note`, 0 security)
  - `X43-0092-01` (`xen/drivers/char/ns16550.c:580`, `ns16550_resume` / `ns16550_init_postirq`): `code-note`, `defect: high`, `trigger under Qubes defaults: low` — uninitialized `uart->resume_timer` passed to `set_timer()` on S3 resume when `uart->irq < 0`, causing NULL pointer dereference in `activate_timer` -> `list_del(&timer->inactive)` on release builds.
  - `X43-0092-02` (`xen/drivers/char/ns16550.c:603`, `ns16550_irq` / `ns16550_init_postirq`): `code-note`, `defect: high`, `trigger under Qubes defaults: low` — unbounded `uart->irq` (from boot command line or PCI `PCI_INTERRUPT_LINE` at line 1459) passed to `smp_intr_init()` and `setup_irq()`, causing NULL dereference of `desc->arch.cpu_mask` / `desc->handler` (`nr_irqs_gsi <= irq < nr_irqs`) or heap OOB past `irq_desc[nr_irqs]`.

Non-memory-safety quirks noted in `LEDGER.tsv` (not reported as leads):
- `ns_read_reg:119` and `ns_write_reg:137`: non-dereferencing NULL-pointer addition UB in `r43` when using I/O ports (already fixed upstream in commit `150b773a48` / `r44`).
- `ns16550_interrupt:185`: unbounded loop on stuck UART hardware in `r43` (fixed upstream in commit `d1b72a9aed` / `r44`).
- `ns16550_setup_preirq:339`: `BAUD_AUTO (-1)` preserved when divisor latch reads 0 in `r43` (fixed upstream in commit `12e50da43d` / `r44`).
- `pci_uart_config:1417,1422`: I/O BAR sizing reads `PCI_BASE_ADDRESS_0` instead of `PCI_BASE_ADDRESS_0 + bar_idx * 4` for `bar_idx > 0`, and masks `~PCI_BASE_ADDRESS_SPACE_IO` instead of `PCI_BASE_ADDRESS_IO_MASK` (still present in `r44`/upstream).
- `_ns16550_resume:532`: checks `uart->bar & PCI_BASE_ADDRESS_MEM_TYPE_64` without first checking that `uart->bar` is an MMIO BAR, which can overwrite `BAR+4` on S3 resume for an I/O BAR with bit 2 set.
- `ns16550_delayed_resume:554`: single file-scope `delayed_resume_tries` shared between `com1` and `com2` can underflow negative if both ports delay-resume concurrently.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0092 LEDGER.tsv`: `OK X43-0092 rows=29` (exit 0).
- `FINDINGS.md` `## LEAD` headers checked against `wave_status.py` `LEAD_RE`: 2 valid leads, 0 malformed.
- No patches, PRs, issues, mails, or Matrix posts were queued (source-review lane only; no guest-reachable security issues).

## Model record (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0092--/2026-12-21T07-10-56-227Z_01a29770-68e3-779b-8e04-a91d47699b50.jsonl`
- Class verification, caller tracing, function-by-function audit, duplicate/variant search, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), all assistant turns; no refusal fallbacks occurred.
