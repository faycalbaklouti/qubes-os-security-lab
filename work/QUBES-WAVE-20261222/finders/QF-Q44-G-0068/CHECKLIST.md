# Bug-Class Sweep Checklist: Q44-G-0068

Chunk: `Q44-G-0068` (`r44`, class `G`, 631 lines, 4 entries):
- `qubes-linux-utils/qrexec-lib/parse-integer.c:1-36` (`qubes_pure_parse_nonneg_ll`)
- `qubes-linux-utils/qrexec-lib/pure.h:1-308` (`qubes_pure_buffer_init_from_nul_terminated_string`, declarations/macros)
- `qubes-linux-utils/qrexec-lib/qube-name.c:1-70` (`qubes_pure_is_valid_qube_name`)
- `qubes-linux-utils/qrexec-lib/unicode-allowlist-table.c:1-217` (`<file-data>`)

All four files are byte-for-byte identical between `r44` and `r43` (`diff -u` returned exit 0 with empty output on each file).

## a. C memory & integer safety
- **`parse-integer.c:5-36` (`qubes_pure_parse_nonneg_ll`)**: Checked loop bounds, signedness, overflow math, and out-parameter writes. Line 12 rejects empty string (`-EINVAL`). Lines 15-18 reject every byte outside ASCII `'0'..'9'` (`-EINVAL`), handling both signed and unsigned `char` safely (`0x80..0xFF` is `< '0'` when signed and `> '9'` when unsigned). Line 26 checks `value > (LLONG_MAX - digit) / 10` before `value = value * 10 + digit`, preventing signed `long long` overflow UB across exact boundaries (`9223372036854775807` accepted, `9223372036854775808` returns `-ERANGE`). On overflow, scanning continues so trailing invalid bytes still return `-EINVAL` instead of `-ERANGE`. Line 34 writes `*out` only on success; `errno` is never read or modified. Non-NULL contract for `untrusted_str` and `out` is documented at `pure.h:280-281`; no non-test callers exist in `r44` (`validator-test.c:201` only).
- **`pure.h:216-225` (`qubes_pure_buffer_init_from_nul_terminated_string`)**: Checked NULL handling and aliasing. Lines 219-220 call `abort()` if `str == NULL` before `strlen(str)` at line 223. `struct QubesSlice` (`pure.h:75-79`) carries `__attribute__((__may_alias__))`, avoiding strict-aliasing UB when viewing `const char *` as `const uint8_t *`. Both `r44` callers (`vm-log.c:310` guarded by `if (!remote_domain)` at `vm-log.c:302`; `xside.c:4806` from `-N` required `optarg` per `xside.c:4570`) pass non-NULL NUL-terminated strings.
- **`qube-name.c:4-70` (`qubes_pure_is_valid_qube_name`)**: Checked all array indexing and `memcmp` bounds. Lines 8-11 enforce `1 <= length <= 31`, guaranteeing `pointer[0]` (line 13) and `pointer[1..length-1]` (lines 23-35) stay within `untrusted_name.length`. Line 43 enforces `length >= 4` before `memcmp(pointer + (length - 3), "-dm", 3)` at line 50 and before `switch (length)` cases `4`, `7`, and `8` (`memcmp` lengths match exact slice lengths at lines 56, 60, 64). No heap allocation, format strings, or uninitialized struct padding exist. Caller `xside.c:4809-4811` additionally checks `s.length >= sizeof(g->vmname)` (`32` bytes at `xside.h:216`) before `memcpy(g->vmname, s.pointer, s.length + 1)`.
- **`unicode-allowlist-table.c:1-217` (`<file-data>`)**: Included inside `switch (code_point)` of `qubes_pure_code_point_safe_for_display(uint32_t)` at `unicode.c:14`. Verified all 217 lines match `    case 0x[0-9a-f]{6}( ... 0x[0-9a-f]{6})?:`, are strictly increasing, disjoint, non-overlapping, and lie within `0x000020..0x0323af` (all `< INT_MAX`, safely promoted to `uint32_t`). No memory access or integer math occurs in the table itself.
- **Non-security note (`pure.h:40-41`)**: Under `#elif defined _WIN32 || defined __CYGWIN__` and `#elif defined __GNUC__`, `QUBES_EXPORT` is written twice with single-parenthesis `__attribute__(dllexport)` / `__attribute__(dllimport)` instead of `QUBES_EXPORT`/`QUBES_IMPORT` with double parentheses. Never compiled on Linux Qubes OS; zero security impact.
- **Non-security note (`pure.h:203-213`)**: Doc comment for `qubes_pure_sanitize_string_safe_for_display` labels `@param str` instead of `untrusted_str` and describes `max_line_length` as max input length, whereas the implementation (`unicode.c:331-368`) safely treats `max_line_length` as output buffer capacity including the NUL terminator (checked against caller `vm-log.c:237,250-285`).

## b. Shared memory & double-fetch
- Checked all four files: `libqubes-pure` operates purely on caller-owned process memory (`const char *`, `struct QubesSlice`, `uint32_t`) with zero shared-memory mappings, Xen grant rings, X11 SHM pages, QubesDB reads, or XenStore reads. No double-fetch is possible within these pure functions.

## c. Path, filename & filesystem safety
- **`qube-name.c:4-70`**: Rejects `/`, NUL, control characters, whitespace, leading `.`, leading `-`, and non-ASCII bytes (`lines 13-35`). Because first character must be `[A-Za-z]` and `/` is excluded, `.`, `..`, and path traversal components cannot pass even though `.` is allowed in subsequent positions (`a..b` cannot traverse without `/`).
- **`unicode-allowlist-table.c:1-217`**: Audited all 115,608 allowed code points across all 217 ranges against Python `unicodedata` (Unicode 15.0.0) and local `libicuuc.so.74` (ICU 74.2 / Unicode 15.1), and compiled `unicode-generator.c` to diff against the checked-in table (only difference is the 622-codepoint CJK Extension I range `U+2EBF0..U+2EE5D` added in Unicode 15.1). Verified **0** surrogates (`U+D800..U+DFFF`), **0** noncharacters, **0** unassigned (`Cn`), **0** C0/C1/DEL controls (`Cc`), **0** format characters (`Cf`), **0** combining marks (`Mn`/`Mc`/`Me`), **0** non-ASCII spaces (`Zs`/`Zl`/`Zp`; only `U+0020`), **0** bidi controls (`RLE`/`LRE`/`RLO`/`LRO`/`PDF`/`LRI`/`RLI`/`FSI`/`PDI`/`ALM`/`LRM`/`RLM`) or RTL classes (`R`/`AL`/`AN`), **0** joiners (`ZWJ`/`ZWNJ`), **0** variation selectors, and **0** regional indicators. Path traversal (`..`, `/`, NUL, symlinks) is enforced in `unicode.c:validate_path()` outside this chunk.
- **Defense-in-depth hardening observations in `unicode-allowlist-table.c` (no demonstrated security impact under Qubes OS threat model)**:
  1. Four `UCHAR_DEFAULT_IGNORABLE_CODE_POINT` Hangul fillers are allowed (`U+115F`, `U+1160` at line 25; `U+3164` at line 133; `U+FFA0` at line 168) because their General Category is `Lo`, Bidi is `L`, and Script is `Hang`. They allow invisible/zero-width characters in `qubes.Filecopy` filenames/symlinks (`unpack.c:340,403,455`), `qubes.Log` lines (`vm-log.c:237`), and `admin.vm.notes.Set` (`qubes/api/admin.py:2754`), though `libqubes-pure` already permits ASCII space `U+0020` and Cyrillic/Greek homoglyphs (`validator-test.c:351-356`) and is not used for dom0 window titles (`xside.c:3365`) or qrexec policy prompts.
  2. Two `UCHAR_EMOJI_PRESENTATION` code points (`U+25FD`, `U+25FE`, line 109, category `Sm`) bypass `unicode-generator.c`'s `U_OTHER_SYMBOL` rejection and may trigger color-emoji font rendering (CBDT/COLR/SVG), slightly broadening font-parser surface without any demonstrated crash or exploit.
  3. 107 `USCRIPT_COMMON` (`Zyyy`) punctuation/symbol code points whose `Script_Extensions` belong exclusively to disallowed RTL/complex scripts (e.g., `U+060C` at line 21, `U+0964..U+0965` at line 22, `U+1802..U+1805` at lines 28-29, `U+1CD3`/`U+1CE9..U+1CFA` at lines 31-36, `U+FD3E..U+FD3F` at line 161) are allowed because `unicode-generator.c` checks `uscript_getScript()` without checking `uscript_getScriptExtensions()`.

## d. Protocol framing & escaping
- **`parse-integer.c:5-36`**: Rejects `\r`, `\n`, spaces, signs, and all non-digits (`lines 12,17`); no line-splitting or framing confusion.
- **`qube-name.c:4-70`**: Strictly restricts bytes to `[A-Za-z][A-Za-z0-9_.-]{0,30}`, preventing CR/LF/NUL/quote/whitespace/shell-metacharacter injection in syslog ident (`vm-log.c:245`), file log output (`vm-log.c:164`), JSON clipboard metadata (`xside.c:875`), and X11 properties (`xside.c:432`).
- **`unicode-allowlist-table.c:1-217`**: Excludes all CR (`0x0D`), LF (`0x0A`), NUL (`0x00`), ESC (`0x1B`), C1 CSI (`0x9B`), LS (`U+2028`), PS (`U+2029`), and bidi overrides (`U+202A..U+202E`, `U+2066..U+2069`). Callers using `qubes_pure_code_point_safe_for_display` directly (e.g., `admin.py:2761`, which explicitly allows `\t\n` for multiline notes) control any additional whitespace policy themselves.

## e. Command & option injection (Shell/C/Python)
- No shell execution, `system()`, `popen()`, `exec*()`, or environment reads exist in any of the four chunk files.
- **`qube-name.c:13-20`**: Requiring the first byte to be `[A-Za-z]` guarantees no validated qube name can start with `-`, eliminating leading-dash option injection when callers pass a validated qube name to CLI tools (e.g., `xside.c:219` `execl(..., "qvm-kill", g->vmname, NULL)` and `xside.c:1248`).
- **`parse-integer.c:12-18`**: Rejects leading `-` and all non-digits.

## f. Policy, authorization & state machine
- **`qube-name.c:4-70` vs `qubes-core-admin/qubes/vm/__init__.py:44-97`**: Compared every validation rule side by side. Length (`1..31`), character set (`[A-Za-z][A-Za-z0-9_.-]*`), and reserved names `*-dm`, `"none"`, `"default"`, and `"Domain-0"` all match.
- **Consistency discrepancy (non-security)**: `qubes-core-admin/qubes/vm/__init__.py:88` also rejects `"Dom0"`, whereas `qube-name.c:55-68` does not reject `"Dom0"`. Under Qubes OS defaults, neither caller of `qubes_pure_is_valid_qube_name` accepts an untrusted qube-supplied domain name (`vm-log.c:311` reads `QREXEC_REMOTE_DOMAIN` set by dom0 `qrexec-daemon` via `qrexec-agent`; `xside.c:4807` reads `-N` passed by dom0/GuiVM `qvm-start-daemon`), and `qubesd` prevents creating a qube named `"Dom0"`. Therefore this is a minor cross-repo consistency mismatch with no cross-boundary exploit path.
- **`parse-integer.c` leading zeros**: Leading zeros (`"00"`, `"010"`) are explicitly allowed per `pure.h:275` and parsed strictly in base 10; no in-tree production callers exist in `r44` that could suffer string-vs-integer confusion.

## g. Network & firewall
- Not applicable: none of the four files touch sockets, netfilter/nftables, routing, DNS, proxies, or network interfaces.

## h. Error paths & resource exhaustion
- **`parse-integer.c:5-36`**: O(n) single pass, O(1) stack memory, no heap allocation, no FDs/locks, no state mutation on error.
- **`pure.h:216-225`**: Single `strlen()` pass, O(1) stack, aborts cleanly on `NULL`.
- **`qube-name.c:4-70`**: Checks `length > 31` before scanning bytes (`line 10`), bounding runtime strictly to at most 31 iterations (O(1) time and stack, zero allocations).
- **`unicode-allowlist-table.c:1-217`**: Compiled into a static lookup/branch table inside `qubes_pure_code_point_safe_for_display`, O(1) per code point, zero allocations or state.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-linux-utils`, `qrexec-lib`, `parse-integer`, `pure.h`, `qube-name`, `unicode-allowlist`, `unicode.c`, and `libqubes-pure`.
- Related historical items in `qrexec-lib` (all outside the four files in `Q44-G-0068`):
  - `QSB-014` (`qrexec-lib/unpack.c`, `libqubes-rpc-filecopy.h`): race condition in Qubes Inter-VM File-Copy mechanism (path/unpack logic lives in `unpack.c` and `unicode.c`, outside this chunk; `unicode-allowlist-table.c` preserves strict control/bidi exclusion).
  - `QSB-087` (`qubes-core-qrexec`): log injection of unsanitized data (motivated `libqubes-pure` display sanitization; `unicode-allowlist-table.c` blocks all control/newline/ESC/bidi sequences).
  - `QSB-118` (`qrexec-lib/pack.c`, `qfile-dom0-agent.c`, `gui-fatal.c`): dom0 error-reporting command injection (not in this chunk).
  - `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide`: `qrexec-lib/unpack.c` directory-name leak and `qrexec-lib/unicode.c` exact-fit truncation in `qubes_pure_sanitize_string_safe_for_display` (both outside this chunk).
  - `QubesOS/qubes-linux-utils#155`, `#156`, `#157`: meminfo-writer, filecopy checksum/chunks, symlink refusal name (all outside this chunk).
- No prior QSB fixes in these four files are incomplete or have unpatched sibling variants.
