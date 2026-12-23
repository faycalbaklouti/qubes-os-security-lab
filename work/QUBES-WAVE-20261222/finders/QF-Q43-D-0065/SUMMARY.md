# Audit Summary: Q43-D-0065

- **Chunk:** `Q43-D-0065` (`tree: r43`, `class: R43D`)
- **File & range:** `qubes-core-admin/qubes/storage/__init__.py:901-1269` (369 lines; identical to `r44` lines 909-1277)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- **Total functions:** 37
- **clean:** 36
- **lead:** 0
- **unreachable:** 1 (`Pool.__neq__` at lines 1013-1014, misspelled Python inequality dunder with zero callers)
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Notes
- No cross-boundary security defects were found in lines 901-1269 under Qubes OS defaults.
- Two dom0-only functional/reliability bugs (no untrusted input, no trust boundary crossed) were documented in `CHECKLIST.md`, `FINDINGS.md`, and `LEDGER.tsv`:
  - `VmCreationManager.__exit__` (`qubes/storage/__init__.py:1198-1205`): unawaited async `volume.remove()` and unguarded `os.rmdir(self.vm.dir_path)` in dom0-only `QubesVM.clone_disk_files` error cleanup.
  - `DirectoryThinPool._init` (`qubes/storage/__init__.py:1222-1223`): `st_dev & 0xFF` minor-number truncation (instead of `os.major()`/`os.minor()`) on dom0 device-mapper lookups with minor >= 256.
- Mechanical gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0065 LEDGER.tsv` exited `0` (`OK Q43-D-0065 rows=37`).
