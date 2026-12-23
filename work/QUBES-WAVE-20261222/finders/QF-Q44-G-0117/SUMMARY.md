# Audit Summary — Chunk Q44-G-0117

- **Chunk:** `Q44-G-0117` (`qubes-core-admin/qubes/storage/__init__.py:899-1277`, tree `r44`, class `G`, 379 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-carbon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-carbon`, `PI_REASONING_LEVEL=high`; retry fallback from `ai-gateway/gemini/gemini-4-neon`)

## Verdict Counts
| Verdict | Count |
|---|---:|
| Total functions | 38 |
| `clean` | 37 |
| `lead` | 0 |
| `unreachable` | 1 |
| `not-built` | 0 |

## Leads by Confidence
- **high:** 0 (none)
- **medium:** 0 (none)
- **low:** 0 (none)

## Key Audit Notes & Non-Security Functional Observations
- **Cross-boundary reachability:** Under Qubes OS defaults, `admin.pool.*` endpoints are default-denied to all qubes (`include/admin-global-{ro,rwx}` empty). Paranoid backup restore (`85-admin-backup-restore.policy`) grants `@tag:backup-restore-mgmt` access to `admin.vm.volume.Import` and `admin.vm.volume.ImportWithSize` strictly on halted `@tag:backup-restore-in-progress` domains (`Storage.import_data` / `Storage.import_data_end`), with volume keys, halted state, permissions, and 19-digit integer sizes validated before reaching `qubes/storage/__init__.py`.
- **`r43` comparison:** Lines `899-1277` are identical between `r43` and `r44` (all `+12/-13` lines in `r43-delta.tsv` sit in lines `238-895`).
- **Dom0-only / non-security observations:**
  1. `VmCreationManager.__exit__` (`1206-1213`): calls `volume.remove()` synchronously without `await`, leaving coroutine `Volume.remove()` implementations (`ThinPool`, `ReflinkVolume`, `ZFSVolume`, `CallbackVolume`) unawaited on `Storage.clone` failure; reachable only via dom0 Python API `QubesVM.clone_disk_files`, not `qubesd` Admin API.
  2. `Pool.__neq__` (`1021-1022`): misnamed dunder (`__neq__` instead of `__ne__`, `unreachable`); Python `!=` uses `object.__ne__ -> Pool.__eq__`, avoiding the truthy-`NotImplemented` bug in `not self.__eq__(other)`.
  3. `Pool.__init__` (`1008-1012`): does not coerce `revisions_to_keep` with `int()` (unlike `ephemeral_volatile` via `parse_bool()` at line `1012` or `Volume.__init__` at line `143`).
  4. `DirectoryThinPool._init` (`1230-1231, 1270`): masks `st_dev` minor with `& 0xFF` (truncating Linux device minors `>= 256` instead of `os.major`/`os.minor`) and uses bare `except:`.
