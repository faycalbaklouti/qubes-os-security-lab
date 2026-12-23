# Audit Summary — Chunk Q44-S-0033

- **Chunk:** `Q44-S-0033` (tree `r44`, class `S`, 255 lines across 3 files in `qubes-core-agent-linux/qubes-rpc/nautilus/`)
- **Files audited:**
  - `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py` (lines 1-81)
  - `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py` (lines 1-94)
  - `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_move_nautilus.py` (lines 1-80)
- **Comparison against `r43`:** All three files are byte-for-byte identical between `r43` and `r44`.
- **Exact model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 6
- **clean:** 3 (`CopyToAppvmItemExtension.get_file_items`, `OpenInDvmItemExtension.get_file_items`, `MoveToAppvmItemExtension.get_file_items`)
- **lead:** 3 (`CopyToAppvmItemExtension.on_menu_item_clicked`, `OpenInDvmItemExtension.on_menu_item_clicked`, `MoveToAppvmItemExtension.on_menu_item_clicked` — all three share the same root cause consolidated into `LEAD Q44-S-0033-01`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)
- **High confidence (0):** none
- **Medium confidence (1):**
  - `Q44-S-0033-01` (`qubes-core-agent-linux/qubes-rpc/nautilus/qvm_copy_nautilus.py:73`, also `qvm_move_nautilus.py:73` and `qvm_dvm_nautilus.py:84,91`): Un-decoded `recent://` `target_uri[7:]` slicing enables cross-qube file substitution (confused deputy) when a peer qube supplies a benign file under a spaced/special-character path alongside a literal percent-encoded twin path (`Q4 Report/contract.pdf` vs `Q4%20Report/contract.pdf`), with `qfile-agent` and `qopen-in-vm` stripping the parent directory in transit. Partially overlaps prior tracker entry `EXP-U12-04` (which recorded the percent-decoding bug only as a functional `bug:low` and did not identify the cross-qube file-substitution scenario).
- **Low confidence (0):** none

## Verification Gate
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0033 LEDGER.tsv`: `OK Q44-S-0033 rows=6` (exit 0).
