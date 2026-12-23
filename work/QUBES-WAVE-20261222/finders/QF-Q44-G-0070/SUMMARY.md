# Audit Summary — Chunk Q44-G-0070

- **Chunk:** `Q44-G-0070` (`r44`, class `G`)
- **Scope:** `qubes-linux-utils/qrexec-lib/unpack.c:1-536` (536 lines, 23 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0070 LEDGER.tsv` -> `OK Q44-G-0070 rows=23` (exit `0`)

## Function Verdict Counts

| Verdict | Count |
|---|---:|
| Total functions | 23 |
| `clean` | 21 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High confidence
None.

### Medium confidence
None.

### Low confidence (defense-in-depth / resource-exhaustion / error-handling)
1. **`Q44-G-0070-01` — `qubes-linux-utils/qrexec-lib/unpack.c:405` (`process_one_file_dir`):**
   - Leaks `path_dup = strdup(untrusted_name)` (up to 16 KiB per created directory) on `mkdirat()` success (`unpack.c:413-416`), allowing untrusted heap growth until process exit when `files_limit == 0` (`qubes.Filecopy`, or `qvm-backup-restore --ignore-size-limit`).
   - Calls `close(safe_dirfd)` without guarding `safe_dirfd != AT_FDCWD` (`unpack.c:414`), and passes un-negated negative `rc` from `qubes_pure_validate_file_name_v2` to `do_exit(rc, untrusted_name)` (`unpack.c:405`).
   - Duplicate status: already tracked in `ADV:50-LOW` (still unfixed in upstream `r44` and `r43`).
2. **`Q44-G-0070-02` — `qubes-linux-utils/qrexec-lib/unpack.c:84` (`wait_for_space`):**
   - Polls `fstatvfs()` every 1 second indefinitely without a timeout or stdin EOF check when `-w` (`set_wait_for_space`) is enabled (e.g., `qvm-backup-restore` running `qfile-dom0-unpacker -w 524288000`), allowing an untrusted sender advertising a large `filelen` and disconnecting to hang the unpacker indefinitely.
   - Uses `f_bsize` instead of POSIX `f_frsize` for `f_bavail` calculation without overflow checks (`unpack.c:96`), and its caller (`process_one_file_reg:372`) ignores a `-1` return on `fstatvfs()` error.
   - Duplicate status: new (not found in `history.tsv` or `ref/tracker`); also present in `r43`.

## Overall Security Assessment

The security-critical isolation invariants of `libqubes-rpc-filecopy`'s unpacker — path canonicalization and traversal prevention (`qubes_pure_validate_file_name_v2` + `opendir_safe`), symlink depth containment (`qubes_pure_validate_symbolic_link_v2`), atomic non-following file creation (`O_TMPFILE` + `linkat(procdir_fd, ...)` / `O_CREAT | O_EXCL | O_NOFOLLOW`), special-file rejection (`EINVAL`), initialized packed status headers, and the newly added `r44` `conflict_handler` code path (`QubesOS/qubes-linux-utils#150`) — held up cleanly across all 23 functions.
