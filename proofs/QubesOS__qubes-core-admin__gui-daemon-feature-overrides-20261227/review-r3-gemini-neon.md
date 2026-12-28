# Independent Cross-Family Code & Shape Review (Round 3 Final Sign-off) - W3-2-01

- **Date:** 2026-12-28
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, independent read-only cross-family review of Claude Sonnet 5.6 fixes)
- **Overall Verdict:** **`SHIP`**
  - **Repo A (`QubesOS/qubes-core-admin`):** **`SHIP`** (confirmed bit-for-bit unchanged on Round-2 `SHIP` tree `76818c3f0e8c14f3730132d7dd4c5509501c3923`)
  - **Repo B (`QubesOS/qubes-core-admin-client`):** **`SHIP`** (both Round-2 blockers resolved and empirically verified; `style-check` `0 failures, 0 warnings`; removal-only shape review verdict `ship` on exact `HEAD^{tree}` `c36a62dcb41696082ea3f07ddfa1fa85ea89688c`)

---

## 1. Reviewed Commits & Exact Tree Hashes

### Repo A: `QubesOS/qubes-core-admin` (`SHIP` - Confirmed Unchanged)
- **Path:** `/tmp/deep-races-20261227/fix-w3-2-01-gui-features/core-admin` (untouched, clean `git status --porcelain=v1 -uall`, 0 `__pycache__` / `*.pyc` / `*.pyo` files, clean `git diff --check`)
- **Branch:** `fix/protect-gui-daemon-features`
- **Base (`origin/main`):** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Commit 1 (production fix):** `daa7d352f40f06b14efeb0cba892b91dacc44ca4` (`gui: restrict GUI daemon overrides to AdminVM and GuiVM`)
  - **Commit 1 tree (`HEAD~1^{tree}`):** `b6af8f2c1cab16246782825875df6705f3dbaa0e`
- **Commit 2 (`HEAD`, tests):** `68e56019c624cdef77911c5354a78c484d4abe22` (`tests: cover GUI feature and guivm permission handlers`)
  - **`HEAD^{tree}`:** `76818c3f0e8c14f3730132d7dd4c5509501c3923` (confirmed bit-for-bit identical to Round-2 `SHIP`)

### Repo B: `QubesOS/qubes-core-admin-client` (`SHIP`)
- **Path:** `/tmp/deep-races-20261227/fix-w3-2-01-gui-features/core-admin-client` (untouched, clean `git status --porcelain=v1 -uall`, 0 `__pycache__` / `*.pyc` / `*.pyo` files, clean `git diff --check`)
- **Branch:** `fix/require-key-sequence-modifier`
- **Base (`origin/main`):** `e25f8150ed9631953c43d79fd1939bcd8ce3d510`
- **Commit 1 (production fix):** `33f8e1ec5a2a82bbbd98fe2d6252733956653e59` (`qvm-start-daemon: require modifier for key sequences`)
  - **Commit 1 tree (`HEAD~1^{tree}`):** `051fe09b93fed34a6e97a91c34d088e730704495`
  - **Diff:** `qubesadmin/tools/qvm_start_daemon.py` (+19/-4, 23 changed non-test lines)
- **Commit 2 (`HEAD`, tests):** `4d29d31f99e0b52c4071d5f65b4835a58cb823d1` (`tests: cover key sequence modifier and invalid int features`)
  - **`HEAD^{tree}`:** `c36a62dcb41696082ea3f07ddfa1fa85ea89688c`
  - **Diff:** `qubesadmin/tests/tools/qvm_start_daemon.py` (+47 lines)
- **Patch export (`patches-client/`):** Fresh and exact match on Commit 1 tree (`051fe09b93fed34a6e97a91c34d088e730704495`), `HEAD^{tree}` (`c36a62dcb41696082ea3f07ddfa1fa85ea89688c`), author (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`), and both commit messages.

---

## 2. Repo B Hygiene, Replay, Test, Linter & `style-check` Verification Ledger

All `git am` replays, 3-arm tests, neighboring suites, linters, and X11 checks ran in fresh `/tmp` scratch clones (removed afterwards). Both source repositories remained untouched and verified clean afterwards.

| Check | Result |
|---|---|
| Clean `git status --porcelain=v1 -uall` | PASS (empty before and after) |
| Tracked/untracked `__pycache__` / `*.pyc` / `*.pyo` | PASS (0 files before and after) |
| Author & committer identity | PASS (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` on both commits) |
| Zero `Co-authored-by` / `Signed-off-by` / `Reviewed-by` trailers | PASS (0 trailers) |
| `git diff --check origin/main..HEAD` | PASS (rc=0, clean) |
| Fresh clone `git am` replay of `patches-client/` - Commit 1 tree | PASS (`051fe09b93fed34a6e97a91c34d088e730704495` identical) |
| Fresh clone `git am` replay of `patches-client/` - `HEAD^{tree}` | PASS (`c36a62dcb41696082ea3f07ddfa1fa85ea89688c` identical) |
| Fresh clone `git am` replay of `patches-client/` - commit messages & authors | PASS (exact match on Commit 1 and Commit 2) |
| Arm A (base `e25f8150` + Commit 2 test file) | PASS (`Ran 32 tests ... FAILED (failures=11, errors=1, skipped=2)` on `test_073` + `test_074`) |
| Arm B (replayed Commit 1 only, base tests) | PASS (`Ran 30 tests ... OK (skipped=2)`) |
| Arm C (replayed `HEAD`) | PASS (`Ran 32 tests ... OK (skipped=2)`) |
| Neighboring suites on Arm C | PASS (`qubesadmin.tests.features` OK, `qubesadmin.tests.tools.qvm_features` OK, `qubesadmin.tests.backup.restore` OK) |
| `pylint --extension-pkg-whitelist=rpm,lxml` (touched prod + test files) | PASS (`10.00/10`, 0 messages, rc=0) |
| `mypy --ignore-missing-imports qubesadmin/tools/qvm_start_daemon.py` | PASS (base vs HEAD multiset identical: 93 pre-existing error/note lines, 0 added, 0 removed, 0 in changed lines) |
| `black -l80 --diff` | PASS (only 5 pre-existing hunks elsewhere in files; 0 changed lines touched) |
| `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-client` (source + replay) | PASS (`0 failures, 0 warnings` on Commit 1 and Commit 2) |
| `style-check --kind shape --base e25f8150... --repo QubesOS/qubes-core-admin-client` (source + replay) | PASS (`0 failures, 0 warnings`; `INFO tree: c36a62dcb41696082ea3f07ddfa1fa85ea89688c`, `INFO size: 23`, `INFO test-ratio: 14/13`) |

---

## 3. Resolution of Round-2 Blockers & Empirical X11 Verification

Both Round-2 blockers are cleanly fixed and empirically verified under `xvfb-run` against `libX11.so.6` (`XStringToKeysym`) and `python-xlib`:

1. **Blocker B1-R2 (`sequence.capitalize()` DoS/functional regression) - RESOLVED:**
   - Removed the `sequence.capitalize()` fallback from `validator_key_sequence()`.
   - Exhaustive check across all 364 `XK_*` constants in `Xlib.XK` (177 mapped non-modifier keysyms): **0** accepted names resolve to `0` in `libX11.so.6` `XStringToKeysym`, and **0** sit in `0xFFE1..0xFFEE`.
   - Case-mismatched keysym matrix (18 names: `return`, `RETURN`, `escape`, `ESCAPE`, `tab`, `TAB`, `SPACE`, `home`, `end`, `delete`, `insert`, `left`, `right`, `up`, `down`, `f1`, `f12`, `backspace` prefixed with `Ctrl-`): all 18 return `False` from `validator_key_sequence()` and `0x0` from `XStringToKeysym()`.
   - Full 78-case default Xvfb matrix (valid mixed-case modifiers, `none`/`disable`, unmodified keys, Shift-only, Mod2-only, malformed/non-str inputs, modifier keysyms): **0 mismatches**.
   - `test_073_key_sequence_requires_modifier` now includes `"Ctrl-return"` and `"Ctrl-escape"` in its rejected subtests.

2. **Blocker B2-R2 (missing `XK_Shift_L..XK_Hyper_R` range check) - RESOLVED:**
   - Verified `XK.XK_Shift_L == 0xFFE1`, `XK.XK_Hyper_R == 0xFFEE`, and that `0xFFE1..0xFFEE` covers the exact 14 standard X11 modifier keysyms (`Shift_L`, `Shift_R`, `Control_L`, `Control_R`, `Caps_Lock`, `Shift_Lock`, `Meta_L`, `Meta_R`, `Alt_L`, `Alt_R`, `Super_L`, `Super_R`, `Hyper_L`, `Hyper_R`). Using the documented hex bounds avoids `pylint` `E1101` (`no-member`) on dynamically populated `Xlib.XK` attributes without adding disable pragmas.
   - Verified with Xlib `set_modifier_mapping()` clearing `Shift`, `Lock`, `Control`, `Mod1`, and `Mod4` (`modmap=[[0], [0], [0], [0], [77], [203], [0], [92]]`): all 14 `Ctrl-<modifier>` sequences and `Ctrl-Num_Lock` return `False`, while `Ctrl-Shift-C` still returns `True`.
   - Verified custom modifier mapping: mapping `Scroll_Lock` (keycode 78) into `Mod3` flips `validator_key_sequence("Ctrl-Scroll_Lock")` from `True` to `False`.
   - Verified short-circuit before `Display()`: `Display()` call count is `0` across early-return inputs (`Return`, `Shift-A`, `Ctrl-`, `Ctrl-return`, `Ctrl-Caps_Lock`, `Ctrl-Super_L`, `Ctrl-Hyper_R`, `none`, `Disable`).
   - Verified `DisplayConnectionError` (`DISPLAY=:99`) returns `False` for `Ctrl-Shift-C`.
   - Verified `retrieve_gui_daemon_options()` across 10 integer feature values (`"not-an-int"`, `""`, `"3.14"`, `"True"`, `"-1"`, `"100"`, `"999999999"` ignored without raising `ValueError`; `"256"`, `"65536"`, `"256000"` accepted).

---

## 4. Strict Removal-Only Shape Review (C5.5 Five Questions)

### Repo B (`QubesOS/qubes-core-admin-client`, `HEAD^{tree}` `c36a62dcb41696082ea3f07ddfa1fa85ea89688c`) - Shape Verdict: **`ship`**

1. **Smallest change fixing the symptom:** Yes. `qubesadmin/tools/qvm_start_daemon.py` changes 23 non-test lines (`+19/-4`, under the 30-line C3.1 threshold; `style-check --kind shape` `0 failures, 0 warnings`). Every changed line is directly required to enforce a non-Shift/non-Mod2 modifier, reject standard and Xmodmap modifier keysyms without breaking `xside.c` case sensitivity, or catch `ValueError` on non-integer `gui-*` features.
2. **Owner of state & duplication:** `validator_key_sequence()` owns key sequence validation and `retrieve_gui_daemon_options()` owns feature parsing in `qubesadmin/tools/qvm_start_daemon.py`. Zero duplicated logic exists across the diff.
3. **Existing helpers/fixtures reused:** Reuses the existing modifier parsing loop in `validator_key_sequence()`, the existing invalid-feature `log.error`/`notify-send`/`continue` path in `retrieve_gui_daemon_options()`, and `TC_00_qvm_start_gui`'s `self.setup_common_args()` / `self.run_common_args()` fixtures in `qubesadmin/tests/tools/qvm_start_daemon.py`.
4. **Hunks/branches/tests to delete:** None.
5. **Changes beyond the bug:** None.

---

## 5. Final Sign-Off Summary

- **Repo A (`QubesOS/qubes-core-admin`):** **`SHIP`** - Commit `68e56019c624cdef77911c5354a78c484d4abe22`, `HEAD^{tree}` `76818c3f0e8c14f3730132d7dd4c5509501c3923` (Commit 1 `daa7d352f40f06b14efeb0cba892b91dacc44ca4`, tree `b6af8f2c1cab16246782825875df6705f3dbaa0e`), confirmed bit-for-bit unchanged.
- **Repo B (`QubesOS/qubes-core-admin-client`):** **`SHIP`** - Commit `4d29d31f99e0b52c4071d5f65b4835a58cb823d1`, `HEAD^{tree}` `c36a62dcb41696082ea3f07ddfa1fa85ea89688c` (Commit 1 `33f8e1ec5a2a82bbbd98fe2d6252733956653e59`, tree `051fe09b93fed34a6e97a91c34d088e730704495`).
