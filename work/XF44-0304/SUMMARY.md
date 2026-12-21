# Summary — XF44-0304 (Chunk X44-0304)

## Scope & Counts

- **Chunk:** `X44-0304` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue, including Qubes patch `0307` adding Intel LPSS PCI IDs at lines 1220–1352) | class `D0` | `xen/drivers/char/ns16550.c:770-2103` (1,334 lines)
- **Functions reviewed:** 8 (7 `built=yes`, 1 `built=no`)
  - `unreachable`: 6 (`pci_uart_config`, `enable_exar_enhanced_bits`, `get_token`, `parse_positional`, `parse_namevalue_pairs`, `ns16550_init`)
  - `lead`: 1 (`ns16550_parse_port_config` — `code-note`, not security)
  - `not-built`: 1 (`ns16550_uart_dt_init` — `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset)
  - `clean`: 0
- **Leads:** 1 total (0 security leads; 1 `code-note` lead)
  - `X44-0304-01` (`xen/drivers/char/ns16550.c:1895`, `code-note`): missing `uart->reg_shift` and single-page fixmap bounds check in `ns16550_parse_port_config()` (`defect: low`, `trigger under Qubes defaults: low`, `confidence: high`).
- **Class changes:** 0 (0 functions moved to `G`; `enable_exar_enhanced_bits` is post-boot dom0-only S3 resume + boot, 6 built functions are `__init` boot-only, and 1 is not built; file remains `D0`).
- **Non-function spans reviewed:** `uart_param[]` and `uart_config[]` tables (770–1354, all 76 PCI entries map to valid `uart_param` indices with no duplicate vendor/device pairs) and unbuilt `#if defined(CONFIG_ACPI) && defined(CONFIG_ARM)` `ns16550_acpi_uart_init()` (2016–2103).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0304 LEDGER.tsv` -> `OK X44-0304 rows=8`
- Checked `r44` `xen-syms` disassembly of `ns16550_setup_preirq` (inlined `enable_exar_enhanced_bits`) on `aws`.
- Checked `r43`, newest upstream `QubesOS/xen` `dev-qubes` (`119f9b8f47`), `xsa-history.tsv` (`-`), and `/srv/qubes-lab/tracker`.
- Hosts used:
  - `aws2` (`boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`)
  - `aws` (`boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`)

## Model Record (from session transcript)

All steps of this lane (discovery, reachability/class check, line-by-line source review, `r44` `xen-syms` disassembly check, upstream/`r43`/XSA/tracker duplicate search, `xenidx.py` caller/variant queries, and writing `LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`) were performed by:

- **`ai-gateway/gemini/gemini-4-neon`** (reasoning level `xhigh`; 100% of assistant messages in transcript, zero refusal fallbacks).
