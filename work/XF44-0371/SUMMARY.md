# Summary - XF44-0371 (Chunk X44-0371)

- **Chunk:** `X44-0371` (`r44`, initial class `BOOT`, 1043 lines, 40 functions)
- **Files:** `xen/drivers/acpi/apei/erst.c:1-843` (36 functions), `xen/drivers/acpi/apei/hest.c:1-200` (4 functions)
- **Tree versions checked:** `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`), `r43` (Xen 4.19.6 + `release4.3` `60777e871b5a`), and newest upstream `/srv/qubes-lab/repos/xen` on `aws` (HEAD `119f9b8f47`, 2026-11-22)

## Counts

| Metric | Count | Details |
|---|---:|---|
| Functions reviewed | 40 | 36 in `erst.c`, 4 in `hest.c` |
| `clean` | 0 | No functions moved to class `G` |
| `lead` (ledger rows) | 2 | `hest_esrc_len`, `apei_hest_parse` (1 unique `code-note` lead: `X44-0371-01`) |
| `unreachable` | 24 | 23 in `erst.c` (boot-only or fatal hardware MCE panic only), 1 in `hest.c` (`acpi_hest_init`, boot-only) |
| `not-built` | 14 | 13 `#ifndef NDEBUG` dead functions in `erst.c` (`!CONFIG_DEBUG`; deleted upstream in `c6bd6cd2db`), 1 `hest_parse_cmc` in `hest.c` (`!CONFIG_X86_MCE`) |
| Unique leads in `FINDINGS.md` | 1 | `X44-0371-01` (`code-note`, not security; `defect: low`, `trigger under Qubes defaults: low`) |
| Security leads | 0 | No guest-, stub-domain-, or driver-domain-reachable paths or inputs |
| Class changes | 22 | 0 moved to `G`; 22 built functions moved `BOOT -> D0` (20 in `erst.c` on fatal MCE panic path, 2 in `hest.c` on dom0 PCI management path); 18 remain `BOOT` (4 built boot-only + 14 `not-built`) |

## Key findings

- **Reachability (`CLASS.md`):** Zero functions in `erst.c` or `hest.c` are reachable by an HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain under Qubes OS defaults (`!CONFIG_XSM` dummy policy). `erst_write()` and its runtime callees execute only during fatal hardware MCE panics (`is_mc_panic` in `mc_panic()` / `mce_delayed_action()`, with `do_mca()` gated by `xsm_do_mca(XSM_PRIV)` before `copy_from_guest()`), and `apei_hest_parse()` / `hest_esrc_len()` execute post-boot only via `pcie_aer_get_firmware_first()` <- `pci_vtd_quirk()` during dom0 PCI operations (`xsm_resource_plug_pci(XSM_PRIV)` / `xsm_domctl(XSM_PRIV)`) on legacy Intel chipsets, reading only firmware `hest_tab`.
- **Lead (`FINDINGS.md`):**
  - `X44-0371-01` (`xen/drivers/acpi/apei/hest.c:101`, `code-note`, `defect: low`, `trigger under Qubes defaults: low`): `apei_hest_parse()` calls `hest_esrc_len(hest_hdr)` (and logs `hest_hdr->type`/`source_id`) before checking remaining bytes against `hest_tab->header.length`, causing an out-of-bounds read of up to 45 bytes (`mc->num_hardware_banks` at +32 or `cmc->num_hardware_banks` at +44) on truncated or count-mismatched firmware HEST tables, compounded by `acpi_hest_init()` omitting a `hest_tab->header.length >= sizeof(*hest_tab)` check. Still present in `r43`, `r44`, and upstream HEAD `119f9b8f47`.
- **Non-lead code observations:** Documented in `FINDINGS.md` (`erst_exec_move_data()` calling `ioremap()`/`iounmap()` under IRQs-disabled `erst_lock` / `#MC` context where `in_irq()` is false; `erst_timedout()` ineffective `(int64_t)` cast and `stall_time == 0` infinite loop in `erst_exec_stall_while_true()`; uninitialized `ctx` register fields in `apei_exec_ctx_init()`; unchecked `map_pages_to_xen()` return values and unchecked `ERST_RANGE_RESERVED` in `erst_init()`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0371 LEDGER.tsv`: `OK X44-0371 rows=40` (exit 0), verified locally on `aws2` and against the published copy in `/srv/qubes-lab/runs/completion-20261212/XF44-0371/LEDGER.tsv` on `aws`.
- `LEDGER.times`: 40 timestamped rows in source order matching `LEDGER.tsv`.
- `FINDINGS.md`: `## LEAD X44-0371-01 | xen/drivers/acpi/apei/hest.c:101 | ...` matches `wave_status.py` `LEAD_RE`.

## Model record

From the session transcript (`PI_SESSION_FILE=/root/.omo/agent/sessions/--srv-lanes-XF44-0371--/2026-12-21T07-58-32-166Z_01a2979b-fce6-7986-94aa-8f092ffd9866.jsonl`):

- **Finding, reachability/class verification, 40-function source review, duplicate/variant checks, and internal audit deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- **Submitted code or public prose written:** none (defensive source-review lane only).
