# Audit Summary: Q43-D-0039

- **Chunk**: `Q43-D-0039` (`qubes-core-admin/qubes/app.py:736-1602`, tree `r43`, class `R43D`, 867 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts

| Category | Count |
|---|---|
| Total functions | 25 |
| `clean` | 24 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

### High (0)
- None.

### Medium (1)
- **LEAD Q43-D-0039-01** (`qubes-core-admin/qubes/app.py:1198`, `Qubes.save`): Any unprivileged qube (`@anyvm`) can unconditionally trigger synchronous full-`qubes.xml` XML serialization and double `fsync()` inside `qubesd`'s single-threaded `asyncio` event loop via default-allowed `qubes.NotifyTools`, `qubes.FeaturesRequest`, or `qubes.NotifyUpdates` calls, stalling `qubesd` across all qubes and amplifying dom0 disk writes. Present identically in `r44` (`qubes/app.py:1533`) and unmitigated by open PR `QubesOS/qubes-core-admin#1023`.

### Low (0)
- None.

## Notable Dom0-Only Reliability Bugs (Non-Security, Not Leads)
- `Qubes._acquire_lock` (`qubes/app.py:1281-1330`) calls `fcntl.lockf(fd, fcntl.LOCK_EX)` *after* the `os.fstat(fd) == os.stat(self._store)` verification loop rather than before.
- `Qubes.save` (`qubes/app.py:1232-1236`) closes the locked descriptor and assigns `self.__locked_fh = fh_new` without ever locking `fh_new` with `fcntl.lockf`, leaving `qubes.xml` unlocked for concurrent dom0 direct-file writers after the first save.
- Neither bug is cross-boundary exploitable because `/var/lib/qubes/qubes.xml` is `0660 root:qubes` in dom0.
