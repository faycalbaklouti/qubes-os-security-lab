# Whole-Chunk Bug-Class Checklist — Q44-G-0069 (`qubes-linux-utils/qrexec-lib/unicode.c:1-368`)

Chunk: `Q44-G-0069` | Tree: `r44` (`r43` identical) | 368 lines | 11 functions

## a. C memory & integer safety
- Checked `qubes_pure_code_point_safe_for_display` (`unicode.c:11-19`): pure `switch` on `uint32_t` against `unicode-allowlist-table.c` (217 ranges, max `0x323af`). No pointer dereferences, defined for all `0..UINT32_MAX`.
- Checked `validate_utf8_char_and_return_len` (`unicode.c:24-106`):
  - Lookahead bounds: reads `untrusted_c[1..3]` only after confirming prior bytes are non-NUL (`0xC2..0xF4` lead byte, `0xA0..0xBF` for `0xE0`, `0x90..0xBF` for `0xF0`, `0x80..0xBF` continuation bytes). Exhaustively verified over all 1-byte/2-byte prefixes and all Unicode scalars `0..0x10FFFF` (including surrogates, overlongs, and `>0x10FFFF`) that it never reads past NUL and always returns in `{-4, -3, -2, -1, 2, 3, 4}` (never `0`).
  - Integer math: `code_point` is `uint32_t` (max 21 bits `0x13FFFF`, no overflow/UB); `untrusted_c` is `const uint8_t *` (unsigned comparisons).
- Checked `validate_path` (`unicode.c:166-239`):
  - Lookahead in `case '.'` (`unicode.c:193-207`) accesses `untrusted_name[i+1]` only when `untrusted_name[i] == '.'` (non-NUL) and `untrusted_name[i+2]` only when `untrusted_name[i+1] == '.'` (short-circuit `&&`).
  - `i++` on `..` (`unicode.c:205`) and `i += (size_t)(utf8_ret - 1)` (`unicode.c:224`) never skip past NUL because all consumed bytes are verified non-NUL.
  - `non_dotdot_components` (`ssize_t`, `unicode.c:174`) cannot overflow in flat address space; `allowed_leading_dotdot` (`size_t`) checked `< 1` before decrement (`unicode.c:202-204`).
  - `COMPILETIME_UNREACHABLE` (`unicode.c:187,217`) and `assert(0)` (`unicode.c:230-233`) are unreachable under loop invariants.
- Checked `flag_check` (`unicode.c:241-249`): casts `allowed` (`0x1F`) to `const uint32_t` via `__typeof__(flags)` before `~`, avoiding signed bit-inversion UB.
- Checked `qubes_pure_string_safe_for_display` (`unicode.c:310-328`):
  - `untrusted_str[i] >= 0x20 && untrusted_str[i] <= 0x7E` (`unicode.c:316`) is signedness-independent (`32..126` positive in both signed and unsigned `char`).
  - `i += utf8_ret` (`unicode.c:321`) only runs when `utf8_ret > 0` (`2..4` verified non-NUL bytes).
  - `assert(line_length == 0)` (`unicode.c:313`): all in-tree callers pass `0` (`qubes-fs-tree-check.c:103,109,145`); `Makefile` and `qubes-utils.spec.in` do not define `-DNDEBUG`.
- Checked `qubes_pure_sanitize_string_safe_for_display` (`unicode.c:330-368`):
  - Output bounds: handles `max_line_length == 0` (`unicode.c:335-337`), sets `max_text_line_length = max_line_length - 1` (`unicode.c:338`), maintains `j <= max_text_line_length`, writes `result[j++] = '\0'` (`unicode.c:366`). Never writes past `result[max_line_length - 1]`; aliasing (`untrusted_str == result`) is also safe because `j <= i` throughout.
  - Signedness/underflow: `j < max_text_line_length` prevents underflow in `max_text_line_length - j` (`unicode.c:355`); `utf8_ret` in line 352 is `-4..-1` (never `INT_MIN`), and in line 355 is `2..4`.
  - Non-security functional/API findings (already tracked in `ADV:50-LOW`):
    1. Line 355 uses `>=` instead of `>`, conservatively dropping a valid multi-byte UTF-8 character that fits exactly into `max_text_line_length - j`. No memory safety or bypass impact.
    2. Line 341 (`while (untrusted_str[i] && j < max_text_line_length)`) dereferences `untrusted_str[i]` before checking `j < max_text_line_length`, and `validate_utf8_char_and_return_len` requires NUL termination, while `pure.h:207` misleadingly documents `max_line_length` as "Maximum length of the input string to process". In Qubes OS (`r44` and `r43`), the sole caller is `qubes-core-agent-linux/qubes-rpc/vm-log.c:237`, which always passes a NUL-terminated `fgets()` buffer (`vm-log.c:261`), so no OOB read is reachable from an untrusted qube.

## b. Shared memory & double-fetch
- Not applicable to `unicode.c`: `libqubes-pure` operates exclusively on caller-owned private buffers (`untrusted_namebuf` / `untrusted_content` in `unpack.c`, `buffer` in `vm-log.c`, `d->d_name` / `readlinkat` heap buffer in `qubes-fs-tree-check.c`, Python `str` code points in `admin.py:2754`). No shared rings, Xen grant pages, X11 SHM, or QubesDB reads occur inside `unicode.c`.

## c. Path, filename & filesystem safety
- Checked `validate_path` (`unicode.c:166-239`), `qubes_pure_validate_file_name_v2` (`unicode.c:251-261`), `qubes_pure_validate_file_name` (`unicode.c:263-268`), `qubes_pure_validate_symbolic_link_v2` (`unicode.c:270-300`), and `qubes_pure_validate_symbolic_link` (`unicode.c:302-308`):
  - Leading `/` always rejected (`unicode.c:178-179`).
  - Empty path rejected unless `QUBES_PURE_ALLOW_NON_CANONICAL_PATHS` (returns `0`, which `qubes_pure_validate_file_name_v2` still rejects via `res > 0` at `unicode.c:260` and `qubes_pure_validate_symbolic_link_v2` rejects via `depth < 2` at `unicode.c:287`).
  - Repeated `/` and `.` rejected unless `QUBES_PURE_ALLOW_NON_CANONICAL_PATHS`; when allowed, neither increments `non_dotdot_components` (`unicode.c:188-198`).
  - `..` allowed only as leading components up to `allowed_leading_dotdot`, and `allowed_leading_dotdot` is zeroed on the first non-`..` component (`unicode.c:199-211`).
  - `qubes_pure_validate_file_name_v2` passes `allowed_leading_dotdot = 0`, rejecting all `..` components.
  - `qubes_pure_validate_symbolic_link_v2` validates `untrusted_name` BEFORE ORing `QUBES_PURE_ALLOW_NON_CANONICAL_PATHS` (`unicode.c:277-283`), enforces `depth >= 2` (blocking top-level symlinks), and passes `(size_t)(depth - 2)` as `allowed_leading_dotdot` for `untrusted_target` (`unicode.c:297-298`). Exhaustive check of 431,340 `(name, target, flags)` combinations confirmed 0 escapes outside the top-level incoming directory component.
  - Caller cross-check: `unpack.c:481-483` never sets `QUBES_PURE_ALLOW_NON_CANONICAL_PATHS` or `QUBES_PURE_ALLOW_TRAILING_SLASH`; `qfile-unpacker.c:130` defaults to `COPY_ALLOW_SYMLINKS | COPY_ALLOW_DIRECTORIES | COPY_ALLOW_NON_CANONICAL_SYMLINKS` (never `COPY_ALLOW_UNSAFE_SYMLINKS` or `COPY_ALLOW_UNSAFE_CHARACTERS` by default); `opendir_safe` (`unpack.c:167-194`) traverses intermediate directories with `O_NOFOLLOW | O_DIRECTORY`.
  - Unicode/control character safety: programmatic verification of all 115,608 code points in `unicode-allowlist-table.c` confirmed zero C0/DEL/C1 controls (`0x00..0x1F`, `0x7F..0x9F`), zero format/bidi controls (`U+061C`, `U+200B..U+200F`, `U+2028..U+202E`, `U+2066..U+2069`, `U+FEFF`), zero combining marks, zero non-ASCII spaces, zero surrogates, and zero code points `> 0x323AF`.

## d. Protocol framing & escaping
- Checked `qubes_pure_code_point_safe_for_display`, `qubes_pure_string_safe_for_display`, and `qubes_pure_sanitize_string_safe_for_display` (`unicode.c:11-113,310-368`):
  - No length expansion during sanitization (every byte or multi-byte sequence maps to at most its original byte length; unsafe 1..4 byte sequences collapse to 1-byte `'_'`).
  - All line-splitting (`\r`, `\n`, `U+0085`, `U+2028`, `U+2029`), NUL, ANSI/CSI (`\x1b`, `0x9B`), and Bidi control code points are rejected or replaced with `'_'`.
  - Note: printable ASCII `0x20..0x7E` is intentionally permitted as display-safe (callers performing shell/HTML/format operations remain responsible for context-appropriate quoting/escaping; `vm-log.c:164-174` uses `syslog(prio, "%s", msg)` and `fprintf(..., "%s", msg)` without format-string injection).

## e. Command & option injection (Shell/C/Python)
- Not applicable inside `unicode.c`: pure C library with no `system()`, `popen()`, `exec*()`, environment reads, or format-string sinks.

## f. Policy, authorization & state machine
- Checked `flag_check` (`unicode.c:241-249`) and flag propagation in `qubes_pure_validate_file_name_v2` / `qubes_pure_validate_symbolic_link_v2` (`unicode.c:255-299`):
  - Unknown flag bits fail closed with `-EINVAL`.
  - `unpack.c:481-483` maps `COPY_ALLOW_*` bits `2..4` cleanly via `>> 2` to `QUBES_PURE_ALLOW_*` bits `0..2`.
  - `QUBES_PURE_ALLOW_UNSAFE_SYMLINKS` (`unicode.c:280-281`) bypasses `untrusted_target` validation (including target charset checks) as documented (`pure.h:297`), while still enforcing valid non-empty `untrusted_name` (`depth > 0`); not enabled under Qubes OS defaults (`qfile-unpacker.c:130`).
  - No persistent/global mutable state exists in `unicode.c`.

## g. Network & firewall
- Not applicable: `unicode.c` performs no networking or firewall processing.

## h. Error paths & resource exhaustion
- Checked all functions in `unicode.c:1-368`:
  - Zero dynamic allocations (`malloc`/`free`), zero file descriptors, zero locks.
  - Strict `O(n)` single-pass linear time over input length (`i` strictly increases on every iteration of every loop; `validate_utf8_char_and_return_len` never returns `0`).
  - All error paths fail closed (`false`, `0`, `-EINVAL`, `-EILSEQ`, `-ENOLINK`).
  - Note on `qubes_pure_string_safe_for_display` (`unicode.c:313`): `assert(line_length == 0)` aborts if a caller passes a nonzero `line_length`; no caller in `r44`/`r43` passes nonzero `line_length`.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-014` (filecopy race condition in `unpack.c` / `qfile-unpacker.c`) and `QSB-015` (chroot escape noted at `unicode.c:142`): `unicode.c`'s canonical path + symlink depth validation (`validate_path`, `qubes_pure_validate_symbolic_link_v2`) closes directory-traversal and symlink-escape vectors cleanly without sibling gaps.
  - `QSB-087` (qrexec log sanitization) and `QSB-118` (`qvm-copy-to-vm` error reporting in `pack.c`): `qubes_pure_sanitize_string_safe_for_display` blocks all control/escape/bidi bytes; no bypass found.
  - `QubesOS/qubes-linux-utils#157` (merged PR): `unpack.c` error reporting for refused symlinks (not a defect in `unicode.c`).
  - `ADV:50-LOW` (`tracker/advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md:59`): already documents the exact two non-security functional/API-contract items in `qubes_pure_sanitize_string_safe_for_display` (`unicode.c:355` conservative `>=` truncation on exact-fit multibyte UTF-8 and `unicode.c:341` / `pure.h:207` NUL-termination requirement).
  - `r43` comparison: `r43` and `r44` are byte-for-byte identical for `unicode.c`, `pure.h`, `unicode-allowlist-table.c`, `unicode-generator.c`, and `Makefile`; `vm-log.c` does not exist in `r43`.
  - Cross-repo sibling check (`qubesidx.py similar` and `query`): checked `qubes-gui-daemon/gui-daemon/xside.c:3365-3467` (`validate_utf8_char`, `sanitize_string_from_vm`) and `qubes-app-linux-split-gpg/src/gpg-common.c:145-248` (`validate_utf8_char`, `sanitize_string_from_vm`); `unicode.c` improves on both by decoding code points and applying the ICU-generated allowlist (`qubes_pure_code_point_safe_for_display`).
