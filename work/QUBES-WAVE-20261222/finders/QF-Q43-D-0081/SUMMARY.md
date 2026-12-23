# Audit Summary — Chunk Q43-D-0081

- **Chunk:** `Q43-D-0081` (`tree: r43`, `class: R43D`)
- **File & Line Range:** `qubes-core-admin/qubes/vm/qubesvm.py:1-333` (333 lines)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0081 LEDGER.tsv` -> `OK Q43-D-0081 rows=14` (exit `0`)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 14 |
| `clean` | 13 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **`LEAD Q43-D-0081-01`** (`qubes-core-admin/qubes/vm/qubesvm.py:84`, `_setter_kernelopts`): accepts XML 1.0 illegal ASCII control characters `\x0b` (VT) and `\x0c` (FF) that pass `qubes.property.sanitize` (`string.printable` at `qubes/__init__.py:438`), committing an unserializable value into `qubesd` live memory before `app.save()` fails with `lxml.etree` `ValueError` and breaks all subsequent `qubes.xml` saves system-wide until reset or restart. Reachable under default Qubes OS 4.3 policy from `@tag:backup-restore-mgmt` during `--paranoid-mode` backup restore (`85-admin-backup-restore.policy:17`) or from a delegated `admin-local-rwx` caller. Already tracked in `history.tsv` / `ref/tracker` (`ADV:11-LOW-dom0-qubesd-startup-and-save-failures`, `core-admin.md` M3, not sent upstream), still unfixed in both `r43` and `r44`, with 4 sibling unguarded string properties (`QubesVM.bootmode`, `TemplateVM.appvm_default_bootmode`, `RemoteVM.transport_rpc`, `RemoteVM.remote_name`).

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.
