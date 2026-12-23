# Audit Summary — Chunk Q44-S-0032

- **Chunk:** `Q44-S-0032` (`tree`: `r44`, `class`: `S`, `priority`: `S11`, `repo`: `qubes-core-agent-linux`)
- **Files reviewed (125 lines total; byte-for-byte identical in `r43`):**
  - `qubes-core-agent-linux/qubes-rpc/caja/qvm_copy_caja.py:1-34`
  - `qubes-core-agent-linux/qubes-rpc/caja/qvm_dvm_caja.py:1-57`
  - `qubes-core-agent-linux/qubes-rpc/caja/qvm_move_caja.py:1-34`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Counts

| Metric | Count |
| --- | ---: |
| Total functions | 6 |
| `clean` | 6 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Key Notes

- No cross-boundary security vulnerabilities were found in any of the 6 Caja extension functions (`get_file_items` and `on_menu_item_clicked` across copy, move, and open-in-dvm).
- All subprocess calls use `shell=False` with GLib `Gio.File.get_path()` outputs (guaranteed `None`, which raises `TypeError` before `exec`, or an absolute `/`-prefixed path), `qvm_dvm_caja.py` redirects both stdout and stderr to `os.devnull` (preventing `nohup.out` creation), and downstream helpers (`qvm-copy-to-vm.gnome`, `qubes-fs-tree-check.c`, `qfile-agent.c`, `qvm-open-in-vm`, `qopen-in-vm.c`) handle paths safely in `r44` (with QSB-119 fixed).
- Non-security intra-VM functional/reliability discrepancies versus the newer Nautilus extensions (missing URI-scheme/`None`-path guard, synchronous `subprocess.call` blocking Caja UI on copy/move, `return` instead of `continue` on `is_gone()` in `qvm_dvm_caja.py`, unwaited `Popen`, and `devnull` FD not closed on `TypeError`) are documented in `CHECKLIST.md` and `LEDGER.tsv` and do not cross a Qubes OS trust boundary.
