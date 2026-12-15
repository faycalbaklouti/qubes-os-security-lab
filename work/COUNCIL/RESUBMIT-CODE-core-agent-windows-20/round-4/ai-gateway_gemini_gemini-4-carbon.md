1. The smallest change that fixes the reported symptom is to NUL-terminate the first line read from standard input within the existing 4096-byte limit in `wWinMain()` (`src/qubes-rpc-services/open-url/open-url.c`) and pass it to `ShellExecuteA()` only if it begins with `http://`, `https://`, or `ftp://` and contains only printable ASCII bytes other than space, double quote, and backslash. Beyond that core fix, the diff also refuses first lines longer than 4096 bytes instead of truncating them (`open-url.c:39,43,51-55`) and captures `win_perror()`'s return value with an `ERROR_GEN_FAILURE` fallback when `ShellExecuteA()` fails with `GetLastError() == 0` (`open-url.c:80-81`), both matching what `omeg` reviewed and approved on `QubesOS/qubes-core-agent-windows#20` (https://github.com/QubesOS/qubes-core-agent-windows/pull/20#pullrequestreview-6285063132 and https://github.com/QubesOS/qubes-core-agent-windows/pull/20#pullrequestreview-6286154797).

2. `wWinMain()` in `src/qubes-rpc-services/open-url/open-url.c:27-85` is the sole function in the binary and owns all request state. Each operation appears in one place:
- Request buffer size and read limit (`BufferSize + 2`): `src/qubes-rpc-services/open-url/open-url.c:39` (allocation) and `src/qubes-rpc-services/open-url/open-url.c:43` (`QioReadUntilEof` bound).
- First-line extraction and CRLF stripping (`lineEnd`, `urlSize`): `src/qubes-rpc-services/open-url/open-url.c:46-49`.
- Empty or oversized URL check and NUL termination: `src/qubes-rpc-services/open-url/open-url.c:51-56`.
- Case-insensitive scheme allow-list (`http://`, `https://`, `ftp://`): `src/qubes-rpc-services/open-url/open-url.c:63-64`.
- Command-line-safe ASCII byte check across `urlSize` bytes and refusal branch: `src/qubes-rpc-services/open-url/open-url.c:65-75`.
- `ShellExecuteA()` error logging and non-zero exit code fallback: `src/qubes-rpc-services/open-url/open-url.c:80-81`.

3. Existing helpers, constants, and fixtures checked across `qubes-core-agent-windows` and `qubes-windows-utils`:
- Reused by the patch: `QioReadUntilEof()` (`qubes-windows-utils` `include/qubes-io.h:57`, `src/qubes-io.c:66`), `LogError()`, `LogDebug()`, and `win_perror()` (`qubes-windows-utils` `include/log.h:109,121,132`, `src/log.c:601`), local constant `BufferSize` (`src/qubes-rpc-services/open-url/open-url.c:35`), and CRT `_strnicmp()` (already used for prefix checks in `src/qubes-rpc-services/set-gui-mode/set-gui-mode.c:44,53`).
- Not present in either repository: any line-reading helper, URL scheme/character validator, or automated test fixture (`Fixtures: none` in `qubes-core-agent-windows.md`).
- Searched: all headers in `qubes-windows-utils/include/*.h`, all sibling RPC handlers under `src/qubes-rpc-services/`, `qubes-core-agent-linux` (`qubes-rpc/qubes.OpenURL` and `qubes-rpc/qvm-open-in-vm`), and `git grep` across `qubes-core-agent-windows` and `qubes-windows-utils` for `QioRead`, `ShellExecute`, `_strnicmp`, `strncmp`, `win_perror`, `untrusted`, `OpenURL`, `Url`, `UrlIs`, `PathIs`, `shlwapi`, `InternetCrack`, `WinHttp`, `memchr`, `isspace`, and `isprint`.

4. No hunks, branches, or tests should be deleted. Dropping the previous one-caller helpers (`ReadUrlLine`, `IsAllowedUrl`) and redundant pre-exit `free()` calls already reduced the patch to inline logic in `wWinMain()`; every remaining branch handles a reproduced defect (missing NUL termination, multi-line or oversized input, non-web schemes or local paths, command-line argument splitting via quotes/spaces/backslashes/control bytes) or `omeg`'s inline review suggestion on `#20`. No unit tests exist or were added, so no test exercises a guard instead of a behaviour.

5. Changes beyond the bug:
- Public behaviour on schemes and characters: `qubes.OpenURL` no longer opens local paths, `file://`, or other registered Windows URI schemes, and refuses unencoded spaces, double quotes, backslashes, control bytes (including embedded NUL and bare CR), and non-ASCII bytes with `ERROR_INVALID_PARAMETER` (`87`), accepting only RFC 3986 ASCII `http://`, `https://`, and `ftp://` URLs.
- Line framing and length limit: only the first LF- or CRLF-terminated line is processed (subsequent lines are ignored, matching `read -r url` in Linux `qubes.OpenURL`); empty lines (such as LF-only, which previously reached `ShellExecuteA()` and exited with `2`) and first lines exceeding 4096 bytes (previously truncated to 4096 bytes) now return `ERROR_INVALID_PARAMETER` (`87`).
- `ShellExecuteA()` failure return value: failures where `ShellExecuteA()` returns `<= 32` without setting `LastError` now return `ERROR_GEN_FAILURE` (`31`) instead of `0` (`ERROR_SUCCESS`).
- Operators, defaults, packaging, and existing tests: unchanged.

BLOCKING: none
NON-BLOCKING:
- `style_check.py --kind shape` reports `WARN size: 39 changed non-test code lines` (33 insertions and 6 deletions, 18 net executable lines) under C3.1 | Record a one-sentence explanation for the >30-line diff count in the lane note before submission so C8 row 12 has no unanswered warning.
- Commit message body sentence 2 (`round-4-shape.patch` lines 7-9) puts three technical identifiers (`open-url`, `ShellExecuteA()`, and the `calc.exe` path) in one sentence (D0 check W11) | Keep the current signed/reviewed commit if avoiding re-test churn, or if the commit message is edited for any other reason, refer to the service in plain words so at most two code identifiers appear in that sentence.
CHOICE: n/a
VERDICT: ship
