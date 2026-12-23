# Audit Summary: Q44-S-0019

- Chunk: `Q44-S-0019` (`r44`, class `S`)
- Files: `qubes-core-admin/qubes/config.py:1-129`, `qubes-core-admin/qubes/exc.py:1-414`, `qubes-core-admin/qubes/log.py:1-80` (623 lines)
- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Ledger check: `OK Q44-S-0019 rows=34` (exit code 0)

## Verdict Counts
- Total functions: 34
- `clean`: 31
- `lead`: 0
- `unreachable`: 3 (`QubesVMNotSuspendedError.__init__`, `QubesNoTemplateError.__init__`, `QubesNotImplementedError.__init__`)
- `not-built`: 0

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## Non-Security Observations
- `qubes-core-admin/qubes/exc.py:384-393`: `QubesVolumeRevisionNotFoundError`, `QubesPoolNotFoundError`, and `QubesVolumeNotFoundError` inherit only from `KeyError` (not `QubesException` or `ProtocolError`), so `qubesd` treats them as unhandled exceptions and aborts the client connection without a `0x32` exception reply. Not a cross-boundary security issue because all callers require privileged `admin.vm.volume.Revert`/`CloneTo` permissions and fail closed before modifying storage.
- `qubes-core-admin/qubes/exc.py:199-202` + `qubes/app.py:1819`: `QubesPoolInUseError.__init__` expects `pool_name` in r44 (formatting `{!r}`), while `Qubes.remove_pool` still passes a `Pool` object (`Pool.__repr__` includes object `id()` and LVM/ZFS names). Not reachable by untrusted qubes under Qubes OS defaults (`admin.pool.Remove` requires global write permission on `dom0`).
- `qubes-core-admin/qubes/config.py:52-65` + `qubes/backup.py:293`: `Backup.FileToBackup` looks up `qubes.config.system_path["qubes_base_dir"]`, whereas `qubes_base_dir` is a module attribute rather than a `system_path` key (dom0-only backup creation path).
