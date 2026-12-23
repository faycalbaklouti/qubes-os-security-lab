# Audit Summary: Q43-D-0033

- **Chunk**: `Q43-D-0033` | Tree: `r43` | Class: `R43D`
- **Target**: `qubes-linux-utils/qrexec-lib/unpack.c:1-393` (393 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0033 LEDGER.tsv` -> `OK Q43-D-0033 rows=17` (exit 0)

## Counts

- **Total functions**: 17
- **clean**: 15
- **lead**: 2
- **unreachable**: 0
- **not-built**: 0

## Leads grouped by confidence

### High confidence (0)
- None.

### Medium confidence (0)
- None.

### Low confidence (2)
1. **`Q43-D-0033-01` — `qubes-linux-utils/qrexec-lib/unpack.c:148` (`fix_times_and_perms`)**: `fchmod(fd, untrusted_hdr->mode & 07777)` preserves untrusted `S_ISUID`/`S_ISGID`/`S_ISVTX` bits and ignores `umask` on unpacked regular files and directories. New for `qubes-linux-utils`; present in both `r43` and `r44`. Mitigated under default Qubes VM mounts (`nosuid,nodev` on `/home`, `/rw`, `/tmp`, and `0700` `QubesIncoming`), requiring non-default non-`nosuid` destination paths or a cross-FS move in a multi-user environment for privilege escalation.
2. **`Q43-D-0033-02` — `qubes-linux-utils/qrexec-lib/unpack.c:272` (`process_one_file_dir`)**: Returning early after `mkdirat` leaks `path_dup = strdup(untrusted_name)` (up to 16 KiB per created directory, unbounded in `qfile-unpacker` where `files_limit == 0`, and in `qfile-dom0-unpacker` with `UPDATES_MAX_FILES=0`) and calls `close(safe_dirfd)` without guarding `AT_FDCWD`. Already tracked in `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide` (patched locally in `ref/tracker`, not yet submitted/fixed upstream); present in both `r43` and `r44`.

## Notable non-security defects observed
- `process_one_file_dir:264`: passes negative errno `rc` from `qubes_pure_validate_file_name_v2` to `do_exit(rc, untrusted_name)` without negating it (present in `r43` and `r44`; patched locally in `ref/tracker/patches/qubes-linux-utils.patch`).
- `process_one_file_link:318`: reports `untrusted_content` (symlink target) instead of `untrusted_name` on validation failure (already fixed in `r44` via merged PR `QubesOS/qubes-linux-utils#157`).
- `wait_for_space:77-91` & `process_one_file_reg:228`: when `-w` is used (not default `qubes.Filecopy`), loops indefinitely without timeout or stdin EOF check on an oversized `filelen`, multiplies `f_bsize` instead of `f_frsize`, and ignores `-1` return from `wait_for_space`.
- `validate_utime_nsec:127` & `process_one_file_reg:244-247`: rejects invalid nanoseconds via `errx(1, ...)` after `linkat` has already linked the `0700` `O_TMPFILE`, skipping `send_status_and_crc` (still exits non-zero `1`).
