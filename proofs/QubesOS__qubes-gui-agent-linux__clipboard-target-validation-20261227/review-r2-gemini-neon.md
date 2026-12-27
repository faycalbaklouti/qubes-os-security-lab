# Independent Cross-Family Code & Shape Review (Round 2) — W3-2-02 (`QubesOS/qubes-gui-agent-linux`)

- **Verdict:** **`SHIP`**
- **Shape Review Verdict:** **`ship`**
- **Reviewer:** Gemini 4 Neon (independent cross-family reviewer; author: Claude Sonnet 5.6)
- **Repository:** `QubesOS/qubes-gui-agent-linux` (`/tmp/deep-races-20261227/fix-w3-2-02-clipboard-targets/repo`, audited read-only)
- **Base Commit (`origin/main`):** `da90c4ff73e9db5f6a25971af29737cce039d149` (tree `1f6f62c041b096257e409509af919588bd2398e6`)
- **Reviewed Commit 1 (production fix):** `de1c1cec0da98981792073f5da43ac31730299ee`
  - **Commit 1 Tree (`de1c1cec^{tree}`):** `00f7ccf4f2e958e6026d5242a0611b59c53e3734`
- **Reviewed Commit 2 (`HEAD`, test commit):** `cbef9327534d00bce3137d094d4ee94f65c6498d`
  - **HEAD Tree (`HEAD^{tree}`):** `43a62257c5d5e40169645992b4753b99bdcdc925`

---

## 1. Round-1 Blocker Resolution Audit

All four Round-1 blockers from `review-gemini-neon.md` are resolved cleanly and verified empirically:

1. **Blocker 1 (UTF-8 continuation bytes smuggling 8-bit C1 controls via `XA_STRING` / `COMPOUND_TEXT`) — RESOLVED:**
   - `gui-agent/vmside.c` now maps `XA_STRING` to `XStringStyle`, validates all text targets with `is_valid_clipboard_string_from_vm()`, keeps `XStringListToTextProperty()` only for `UTF8_STRING` (`XUTF8StringStyle`), and converts `XA_STRING` (`XStringStyle`) and `COMPOUND_TEXT` (`XCompoundTextStyle`) via `Xutf8TextListToTextProperty(g->display, ptr, 1, convert_style, &ct)` with `< 0` error handling.
2. **Blocker 2 (tautological 3-way `convert_style` disjunction) — RESOLVED:**
   - Removed from `gui-agent/vmside.c:1550`; validation guard is now `if (!is_valid_clipboard_string_from_vm((unsigned char *)g->clipboard_data))`.
3. **Blocker 3 (missing `0xF4` mutation coverage and C1 boundary / smuggling tests) — RESOLVED:**
   - `gui-agent/tests/test_clipboard_selection.c` now covers `U+100000` (`\364\200\200\200`), `U+10FFFF` (`\364\217\277\277`), invalid `U+110000` (`\364\220\200\200`), C1 edges (`\302\200`, `\302\237`, `\302`, `\302\240`), `\r\n` vs bare `\r`, and `Xutf8TextPropertyToTextList()` decoding of `A\303\233201~id` on `XA_STRING` and `COMPOUND_TEXT`. Reverting only `case 0xF4: total_size = 4;` now fails the test (`SIGABRT`, exit 134).
4. **Blocker 4 (`-Wmissing-prototypes` on test and `XGetWindowProperty` hygiene) — RESOLVED:**
   - Added `int vmside_main(int argc, char **argv);` prototype, `#include "../vmside.c"`, `True` delete flag on `XGetWindowProperty()`, and `assert(type == targets[t])` on rejected inputs. Compiles with 0 warnings under both GCC and Clang strict `-Werror` flags.

---

## 2. Repository Hygiene, Patch Replay, Build, Test, Mutation & Style-Check Verification

All builds, replays, sanitizer runs, empirical Xlib probes, and mutations ran in fresh `/tmp` scratch clones (`repo` remained untouched and verified clean afterward):

| Check | Result | Evidence |
|---|---|---|
| Clean `git status --porcelain=v1 --ignored` | **PASS** | Empty output; `git ls-files --others` empty; target repo verified unchanged after all checks |
| Zero tracked/untracked binaries or `__pycache__` | **PASS** | Full directory walk + `git ls-tree -r --name-only HEAD` found zero `__pycache__`, `.pyc`, `.pyo`, `.o`, `.so`, `.a` |
| Clean 2-commit split | **PASS** | Commit 1 (`de1c1cec`): `gui-agent/encoding.c` (+4), `gui-agent/vmside.c` (+13/-5); Commit 2 (`cbef9327`): `gui-agent/tests/test_clipboard_selection.c` (+158) |
| Author / committer / trailers | **PASS** | Both commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`; zero `Co-authored-by`, `Signed-off-by`, or `Reviewed-by` trailers in commits and exported `patches/*.patch` |
| Fresh `/tmp` scratch clone `git am patches/*.patch` replay onto `da90c4ff` | **PASS** | Applied cleanly; replayed Commit 1 tree `00f7ccf4f2e958e6026d5242a0611b59c53e3734` = original (`EXACT`); replayed `HEAD^{tree}` `43a62257c5d5e40169645992b4753b99bdcdc925` = original (`EXACT`) |
| Arm 2: Commit 1 (`de1c1cec`) alone — strict GCC production build | **PASS** | GCC 13.3 `-g -Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes -Wold-style-declaration -Wold-style-definition`: all 6 `gui-agent` C files (`vmside.c`, `encoding.c`, `txrx-vchan.c`, `error.c`, `list.c`, `clipboard-png.c`) compile with 0 warnings |
| Arm 2: Commit 1 (`de1c1cec`) alone — strict Clang production build | **PASS** | Clang 18.1 `-g -Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes -Wold-style-definition`: all 6 `gui-agent` C files compile with 0 warnings |
| Strict GCC & Clang compile of Commit 2 test (`HEAD`) | **PASS** | Both GCC and Clang compile `gui-agent/tests/test_clipboard_selection.c` with 0 warnings under the full strict `-Werror` flag sets |
| Arm 1: Base (`da90c4ff`) + Commit 2 test (ASan+UBSan under Xvfb) | **PASS (reproduced bug)** | Fails as expected at `test_clipboard_selection.c:95`: `check_decoded: Assertion '!(*p == 0xC2 && p[1] >= 0x80 && p[1] <= 0x9F)' failed` (`SIGABRT`) |
| Arm 3: `HEAD` (`cbef9327`) GCC & Clang ASan+UBSan under Xvfb | **PASS** | `clipboard selection validation: PASS` (`rc=0`, 24 expected `Invalid clipboard data from VM` lines, zero ASan/LSan/UBSan findings) across both GCC and Clang and all 5 locale configs (`LC_ALL=C.UTF-8`, `LC_ALL=C`, `LC_ALL=POSIX`, `LC_ALL=en_US.utf8`, unset) |
| Mutation 1: revert ONLY `case 0xF4: total_size = 4;` | **PASS (killed)** | Fails (`SIGABRT`) at `test_clipboard_selection.c:143`: `is_valid_clipboard_string_from_vm(...) == cases[i].valid` |
| Mutation 2: revert `Xutf8TextListToTextProperty()` to raw `XStringListToTextProperty()` | **PASS (killed)** | Fails (`SIGABRT`) at `test_clipboard_selection.c:95`: C1 assertion in `check_decoded` |
| Mutation 3: revert ONLY `0xC2 0x80..0x9F` C1 check in `encoding.c` | **PASS (killed)** | Fails (`SIGABRT`) at `test_clipboard_selection.c:143` |
| Mutation 4: revert `XStringStyle` back to `XTextStyle` in `vmside.c` | **PASS (killed)** | Fails (`SIGABRT`) at `test_clipboard_selection.c:95`: C1 assertion in `check_decoded` |
| `style-check --kind commit-msg --repo QubesOS/qubes-gui-agent-linux` | **PASS** | Commit 1: `0 failures, 0 warnings` (52 chars); Commit 2: `0 failures, 0 warnings` (36 chars) |
| `style-check --kind shape --repo QubesOS/qubes-gui-agent-linux` | **PASS** | `0 failures, 1 warnings` (`tree: 43a62257c5d5e40169645992b4753b99bdcdc925`, `size: 22`, informational `WARN test-ratio: 115 test code lines for 12 non-test lines`, under 120-line FAIL threshold) |

---

## 3. Empirical UTF-8 C1 Smuggling Verification via Real `Xutf8TextPropertyToTextList()`

Tested live against `HEAD` (`process_xevent_selection_req()` + `encoding.c`) with ASan+UBSan under `Xvfb`, both without `setlocale()` (matching `vmside.c` runtime) and with `setlocale(LC_ALL, "")` under `C.UTF-8`, `C`, and `en_US.utf8`:

| Payload | Target | Wire Hex (`XGetWindowProperty`) | `Xutf8TextPropertyToTextList()` Decoded Hex (`rc`) | Result |
|---|---|---|---|---|
| `'AÛ201~id'` (`41 c3 9b 32 30 31 7e 69 64`) | `XA_STRING` | `41 db 32 30 31 7e 69 64` | `41 c3 9b 32 30 31 7e 69 64` (`rc=0`) | **PASS** (no C1 `c2 9b`, no ESC) |
| `'AÛ201~id'` | `COMPOUND_TEXT` | `41 db 32 30 31 7e 69 64` | `41 c3 9b 32 30 31 7e 69 64` (`rc=0`) | **PASS** (no C1 `c2 9b`, no ESC) |
| `'AÛ201~id'` | `UTF8_STRING` | `41 c3 9b 32 30 31 7e 69 64` | `41 c3 9b 32 30 31 7e 69 64` (`rc=0`) | **PASS** |
| `'AÝ52;c;dGVzdA==Ü'` (`41 c3 9d ... c3 9c`) | `XA_STRING` | `41 dd 35 32 3b 63 3b 64 47 56 7a 64 41 3d 3d dc` | `41 c3 9d ... c3 9c` (`rc=0`) | **PASS** (no C1 `c2 9d`/`c2 9c`) |
| `'AÝ52;c;dGVzdA==Ü'` | `COMPOUND_TEXT` | `41 dd 35 32 3b 63 3b 64 47 56 7a 64 41 3d 3d dc` | `41 c3 9d ... c3 9c` (`rc=0`) | **PASS** (no C1 `c2 9d`/`c2 9c`) |
| `'AÝ52;c;dGVzdA==Ü'` | `UTF8_STRING` | `41 c3 9d ... c3 9c` | `41 c3 9d ... c3 9c` (`rc=0`) | **PASS** |
| `U+1F600` (`f0 9f 98 80`) | `XA_STRING` | `3f` (`?`) | `3f` (`rc=0`) | **PASS** (no raw `0x80..0x9F` bytes) |
| `U+1F600` | `COMPOUND_TEXT` | `1b 25 47 f0 9f 98 80 1b 25 40` | `f0 9f 98 80` (`rc=0`) | **PASS** (standard Compound Text UTF-8 segment; clean decode) |
| `U+1F600` | `UTF8_STRING` | `f0 9f 98 80` | `f0 9f 98 80` (`rc=0`) | **PASS** |

Additional empirical checks (all **PASS** across all 4 locale modes):
- **Exhaustive 2-byte UTF-8 sweep:** All 1,888 valid 2-byte codepoints (`U+00A0..U+07FF`) x 3 targets (5,664 live selection requests) produced zero raw `0x80..0x9F` / `0x1B` / `0x7F` bytes on `XA_STRING` wire, zero C1/ESC/C0/DEL characters after `Xutf8TextPropertyToTextList()`, and valid UTF-8 output under `is_valid_clipboard_string_from_vm()`.
- **Rejected inputs and empty clipboard:** `A\x1b[31mB`, `A\xc2\x9b201~id`, `A\xc2\x9d52;c;dGVzdA==\xc2\x9c`, `A\rB`, `\xf4\x90\x80\x80`, `\xc2\x80`, `\xc2\x9f`, `\xc2`, and `""` all returned `wire_len=0` with `type == target` across `XA_STRING`, `COMPOUND_TEXT`, and `UTF8_STRING`.
- **Exact-size heap ASan check:** 17 truncated, surrogate, overlong, and over-max UTF-8 buffers passed `is_valid_clipboard_string_from_vm()` and `sanitize_string_from_vm()` with zero ASan/UBSan issues.

---

## 4. Removal-Only Shape Review on Final `HEAD^{tree}` (`43a62257c5d5e40169645992b4753b99bdcdc925`)

1. **Smallest change that fixes the symptom, and does the diff do only that?**
   - **Yes (`ship`).** Commit 1 (`de1c1cec`) is 4 lines in `gui-agent/encoding.c` (C1 rejection in `validate_utf8_char()` + missing `case 0xF4: total_size = 4;`) and +13/-5 lines in `gui-agent/vmside.c` (`XTextStyle` -> `XStringStyle`, unconditional validation across all text targets, and `Xutf8TextListToTextProperty()` conversion for `XA_STRING`/`COMPOUND_TEXT`). Commit 2 (`cbef9327`) isolates the regression test in its own commit.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (with file and line):**
   - **UTF-8/control-char validation owner:** `validate_utf8_char()` and `is_valid_clipboard_string_from_vm()` (`gui-agent/encoding.c:26-135`). C1 rejection (`encoding.c:48-50`) and `0xF4` length (`encoding.c:95`) live in one place, serving both `is_valid_clipboard_string_from_vm()` and `sanitize_string_from_vm()`.
   - **Selection target dispatch and encoding owner:** `process_xevent_selection_req()` (`gui-agent/vmside.c:1495-1589`). `convert_style` is mapped once (`vmside.c:1532-1537`), clipboard text is validated once (`vmside.c:1550`), and target encoding branches once (`vmside.c:1557-1566`). No duplicate conditions remain.
   - `g->clipboard_data` is always NUL-terminated when selection ownership is held (`vmside.c:2642-2658` and wipe reset at `vmside.c:1507`).
3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched the repository (`git grep`) for `setlocale`, `clipboard_data`, `is_valid_clipboard_string_from_vm`, `sanitize_string_from_vm`, `XStringListToTextProperty`, `Xutf8TextListToTextProperty`, `convert_style`, `compound_text`, and packaging references to `tests`.
   - Reuses `is_valid_clipboard_string_from_vm()` and libX11's `Xutf8TextListToTextProperty()` (`XStringStyle` / `XCompoundTextStyle`, `<X11/Xutil.h>` already included at `vmside.c:41`). `qubes-gui-agent-linux` has no pre-existing unit test harness, and adding `gui-agent/tests/test_clipboard_selection.c` does not interact with `Makefile`, `debian/`, or `rpm_spec/`.
4. **Hunks, branches, and tests to delete:**
   - **None.** Every hunk in Commit 1 is minimal and mutation-verified; Commit 2's 115 test-code lines (producing a non-blocking informational `WARN test-ratio` in `style-check --kind shape`, 0 failures) are justified because `qubes-gui-agent-linux` has no pre-existing test harness and Commit 2 exercises real X11 `SelectionRequest` + `XGetWindowProperty` + `Xutf8TextPropertyToTextList` across all targets and edge cases.
5. **Changes beyond the bug:**
   - None. Packaging, `version`, `debian/changelog`, `Makefile`, and unrelated files are untouched. Fixing the pre-existing stale log message from `"Out of memory in Xutf8TextListToTextProperty()"` to `"Out of memory in XStringListToTextProperty()"` at `gui-agent/vmside.c:1559` directly disambiguates the two branches introduced in that block.

---

## 5. Final Verdict

**`SHIP`**

- **Exact Commit 1:** `de1c1cec0da98981792073f5da43ac31730299ee` (tree `00f7ccf4f2e958e6026d5242a0611b59c53e3734`)
- **Exact Commit 2 (`HEAD`):** `cbef9327534d00bce3137d094d4ee94f65c6498d` (tree `43a62257c5d5e40169645992b4753b99bdcdc925`)
- **Push only tree:** `43a62257c5d5e40169645992b4753b99bdcdc925`
