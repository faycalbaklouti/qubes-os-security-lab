# Independent Cross-Family Code & Shape Review (Round 2) - W3-2-01

- **Date:** 2026-12-27
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, independent read-only cross-family review of Claude Sonnet 5.6 fixes)
- **Overall Verdict:** **`CHANGES_NEEDED`**
  - **Repo A (`QubesOS/qubes-core-admin`):** **`SHIP`** (all Round-1 blockers resolved and empirically verified; removal-only shape review verdict `ship`; 1 non-blocking 1-line nit noted in tests)
  - **Repo B (`QubesOS/qubes-core-admin-client`):** **`CHANGES_NEEDED`** (Round-1 shape shrink resolved, but Round 2 introduced an empirically verified `XStringToKeysym` DoS/functional regression via `sequence.capitalize()` that also fails removal-only shape review as `shrink`, and dropped the `XK_Shift_L..XK_Hyper_R` range check leaving a gap when XKB/xmodmap clears a modifier slot)

---

## 1. Reviewed Commits & Exact Tree Hashes

### Repo A: `QubesOS/qubes-core-admin` (`SHIP`)
- **Path:** `/tmp/deep-races-20261227/fix-w3-2-01-gui-features/core-admin` (untouched, clean `git status --short`, 0 `__pycache__` / `*.pyc` files)
- **Branch:** `fix/protect-gui-daemon-features`
- **Base (`origin/main`):** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Commit 1 (production fix):** `daa7d352f40f06b14efeb0cba892b91dacc44ca4` (`gui: restrict GUI daemon overrides to AdminVM and GuiVM`)
  - **Commit 1 tree (`HEAD~1^{tree}`):** `b6af8f2c1cab16246782825875df6705f3dbaa0e`
  - **Diff:** `qubes/ext/gui.py` (+48 lines)
- **Commit 2 (`HEAD`, tests):** `68e56019c624cdef77911c5354a78c484d4abe22` (`tests: cover GUI feature and guivm permission handlers`)
  - **`HEAD^{tree}`:** `76818c3f0e8c14f3730132d7dd4c5509501c3923`
  - **Diff:** `qubes/tests/ext_gui.py` (+94 lines)
- **Patch export (`patches-admin/`):** Fresh and exact match on Commit 1 tree (`b6af8f2c1cab16246782825875df6705f3dbaa0e`), `HEAD^{tree}` (`76818c3f0e8c14f3730132d7dd4c5509501c3923`), author, and both commit messages.

### Repo B: `QubesOS/qubes-core-admin-client` (`CHANGES_NEEDED`)
- **Path:** `/tmp/deep-races-20261227/fix-w3-2-01-gui-features/core-admin-client` (untouched, clean `git status --short`, 0 `__pycache__` / `*.pyc` files)
- **Branch:** `fix/require-key-sequence-modifier`
- **Base (`origin/main`):** `e25f8150ed9631953c43d79fd1939bcd8ce3d510`
- **Commit 1 (production fix):** `a0c2625998307736011e5ca909173f30d6d13fcd` (`qvm-start-daemon: require modifier for key sequences`)
  - **Commit 1 tree (`HEAD~1^{tree}`):** `0159e959ab54405d2b2f8f144d1b1229280a18f9`
  - **Diff:** `qubesadmin/tools/qvm_start_daemon.py` (+20/-4)
- **Commit 2 (`HEAD`, tests):** `59396bd272b454e4d008d842455232cddc85e34e` (`tests: cover key sequence modifier and invalid int features`)
  - **`HEAD^{tree}`:** `a0d759560c2a26a25973c213a8421555084363fa`
  - **Diff:** `qubesadmin/tests/tools/qvm_start_daemon.py` (+45 lines)
- **Patch export (`patches-client/`):** Fresh and exact match on Commit 1 tree (`0159e959ab54405d2b2f8f144d1b1229280a18f9`), `HEAD^{tree}` (`a0d759560c2a26a25973c213a8421555084363fa`), author, and both commit messages.

---

## 2. Hygiene, Replay, Test, Linter & `style-check` Verification Ledger

All `git am` replays, test arms, bypass tests, and lint runs executed in fresh `/tmp/rev-w3-2-01-r2-neon-scratch/` clones (removed afterwards); both source repos remained completely clean and unmodified.

| Check | Repo A (`core-admin`) | Repo B (`core-admin-client`) |
|---|---|---|
| Clean `git status --short` | PASS (empty) | PASS (empty) |
| Tracked/untracked `__pycache__` / `*.pyc` | PASS (0 files) | PASS (0 files) |
| Author & committer identity | PASS (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`) | PASS (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`) |
| Zero `Co-authored-by` / `Signed-off-by` | PASS (0 trailers) | PASS (0 trailers) |
| `git diff --check` | PASS (rc=0, clean) | PASS (rc=0, clean) |
| Fresh clone `git am` replay - Commit 1 tree | PASS (`b6af8f2c1cab16246782825875df6705f3dbaa0e` identical) | PASS (`0159e959ab54405d2b2f8f144d1b1229280a18f9` identical) |
| Fresh clone `git am` replay - `HEAD^{tree}` | PASS (`76818c3f0e8c14f3730132d7dd4c5509501c3923` identical) | PASS (`a0d759560c2a26a25973c213a8421555084363fa` identical) |
| Fresh clone `git am` replay - commit messages | PASS (both exact match) | PASS (both exact match) |
| Arm A (base + Commit 2 test file) | `7 failed, 14 passed` (all 7 `TC_72_GuiFeaturePermission` tests fail) | `FAILED (failures=11, errors=1, skipped=2)` (`test_073` + `test_074`) |
| Arm B (Commit 1 only, base tests) | `14 passed` | `Ran 30 tests ... OK (skipped=2)` |
| Arm C (`HEAD`) | `21 passed` | `Ran 32 tests ... OK (skipped=2)` |
| Neighboring test suites | `ext_admin.py`: `4 passed`; `api_admin.py -k 'feature or guivm or property'`: `51 passed, 254 deselected` (with scratch `egg_info`) | `features`: `26 OK`; `tools.qvm_features`: `4 OK`; `backup.restore`: `9 OK` |
| `black -l80 --check` | PASS (`2 files would be left unchanged`) | Not in client CI; `black -l80 --diff` touches only pre-existing hunks, 0 changed lines |
| `pylint` | PASS (`10.00/10`) | PASS (`10.00/10`) |
| `mypy` | PASS (4 pre-existing errors elsewhere; 0 in `qubes/ext/gui.py`) | PASS (2 pre-existing errors in file, multiset identical to base; 0 new) |
| `style-check --kind commit-msg` (source + replayed) | PASS (`0 failures, 0 warnings` on Commit 1 and Commit 2) | PASS (`0 failures, 0 warnings` on Commit 1 and Commit 2) |
| `style-check --kind shape` (source + replayed) | PASS (`0 failures, 1 warnings`: `WARN size: 48` justified by 13-feature tuple + 2 handlers) | PASS (`0 failures, 0 warnings`; `INFO size: 24`, `INFO test-ratio: 14/15`) |
| Round-1 `guivm` bypass empirical re-test | **PASS - BLOCKED** (see Section 3) | N/A |

---

## 3. Repo A (`QubesOS/qubes-core-admin`) Empirical Verification - `SHIP`

All Round-1 blockers (A1 `guivm` reassignment bypass and A2 stale `patches-admin/` export) are resolved.

### Empirical Re-test of Round-1 `guivm` Reassignment Bypass
Tested against real `qubes.Qubes`, `QubesAdminAPI`, `qubes.ext.gui.GUI`, `qubes.ext.admin.AdminExtension`, and `qubes-rpc-policy/85-admin-backup-restore.policy` on replayed `HEAD` (`76818c3f0e8c14f3730132d7dd4c5509501c3923`):

1. Policy check: `85-admin-backup-restore.policy` still grants `AllowResolution (target=dom0)` for `disp-backup-restore -> restored-vm` on `admin.vm.property.Set +guivm` and `admin.vm.feature.Set +gui-allow-fullscreen` (confirming `qubesd` extension enforcement is the active boundary).
2. Direct `disp-backup-restore -> admin.vm.feature.Set` and `Remove` for all 13 `PROTECTED_FEATURES` on `restored-vm` (`guivm=dom0`): **ALL DENIED** (`PermissionDenied: changing this feature is prohibited by qubes.ext.gui.GUI`).
3. Round-1 bypass `disp-backup-restore -> admin.vm.property.Set +guivm` (`b"disp-backup-restore"`) and `admin.vm.property.Reset +guivm`: **BOTH DENIED** (`PermissionDenied: changing this property is prohibited by qubes.ext.gui.GUI`). `restored-vm.guivm` stays `dom0`.
4. Compromised `GuiVM` reassignment attack: `sys-gui -> admin.vm.feature.Set / Remove +gui-allow-fullscreen` on its attached `vm-on-sys-gui` is **ALLOWED**, while `sys-gui -> admin.vm.property.Set +guivm` (`b"dom0"`) and `admin.vm.property.Reset +guivm` are **BOTH DENIED** (`PermissionDenied`).
5. Unprotected features (`gui`, `gui-emulated`) and unrelated properties (`label`, `memory` on `Set` and `Reset`): **ALLOWED**.
6. Headless VM (`dest.guivm = None`) and `AdminVM` target (`dom0`, no `.guivm`): **DENIED** (`PermissionDenied`).
7. `dom0` (`AdminVM`) caller: **ALLOWED** for `admin.vm.property.Set +guivm`, `Reset +guivm`, `admin.vm.feature.Set`, and `Remove`.
8. AST cross-check: `PROTECTED_FEATURES` (13 entries) matches `GUI_DAEMON_OPTIONS` in `qubesadmin/tools/qvm_start_daemon.py` (13 entries) 1-to-1. Audit of `qubes/api/admin.py` (`vm_create`, `vm_property_set`, `vm_property_reset`, `vm_feature_set`, `vm_feature_remove`), `qubes/ext/core_features.py`, `qubes/ext/backup_restore.py`, and `set-created-guivm` found no remaining bypass path into `dom0`'s GUI daemon.

Note: `SUMMARY-R2.md` reported `51 failed` on `qubes/tests/api_admin.py` due to missing `egg_info` entry points in its scratch environment. Generating `egg_info` inside our scratch clone yields **`51 passed, 254 deselected`** on `qubes/tests/api_admin.py -k 'feature or guivm or property'`.

---

## 4. Blocking Findings for Repo B (`QubesOS/qubes-core-admin-client`) - `CHANGES_NEEDED`

Round-1 Blocker B2 (shape shrink: removing `_log_invalid_option`, `_handle_invalid_feature`, `serialize_gui_daemon_options` churn, simplifying `test_074_invalid_int_feature` to reuse `self.run_common_args()`, and using `qvm-start-daemon:` subject prefix) is cleanly resolved. However, Round 2 introduced one empirically proven regression and left one modifier-map security gap in `validator_key_sequence()`:

### Blocker B1-R2 (FUNCTIONAL / DoS REGRESSION + SHAPE VIOLATION `shrink`): `sequence.capitalize()` accepts case-mismatched keysyms that crash `qubes-guid` with `exit(1)`

- **Location:** `qubesadmin/tools/qvm_start_daemon.py:76-78`
  ```python
  keysym = XK.string_to_keysym(sequence)
  if keysym == X.NoSymbol:
      keysym = XK.string_to_keysym(sequence.capitalize())
  ```
- **Mechanism & empirical proof:**
  - `qubes-gui-daemon/gui-daemon/xside.c:4999-5005` parses the key portion directly with libX11's **case-sensitive** `XStringToKeysym(seqp)` and terminates `qubes-guid` immediately on `NoSymbol`:
    ```c
    *key = XStringToKeysym(seqp);
    if (*key == NoSymbol) {
        fprintf(stderr,
            "Error: key sequence (%s) set for %s is invalid\n",
            seq, vmname);
        exit(1);
    }
    ```
  - On base `e25f8150`, `validator_key_sequence()` returned **`False`** for `"Ctrl-return"`, `"Ctrl-RETURN"`, `"Ctrl-escape"`, and `"Ctrl-tab"`, so `qvm-start-daemon` safely ignored those invalid features and started `qubes-guid` normally.
  - On Round-2 `HEAD` (`a0c26259`), empirically verified against `ctypes.CDLL("libX11.so.6").XStringToKeysym`:
    - `"Ctrl-return"` -> `validator=True`, `XStringToKeysym(b"return") = 0x0000` -> **`qubes-guid` `exit(1)`**
    - `"Ctrl-RETURN"` -> `validator=True`, `XStringToKeysym(b"RETURN") = 0x0000` -> **`qubes-guid` `exit(1)`**
    - `"Ctrl-escape"` -> `validator=True`, `XStringToKeysym(b"escape") = 0x0000` -> **`qubes-guid` `exit(1)`**
    - `"Ctrl-tab"` -> `validator=True`, `XStringToKeysym(b"tab") = 0x0000` -> **`qubes-guid` `exit(1)`**
    - Same regression for `"Ctrl-home"`, `"Ctrl-end"`, `"Ctrl-delete"`, `"Ctrl-insert"`, and `"Ctrl-left"`.
  - None of the valid test cases (`"Ctrl-Shift-C"`, `"CTRL-SHIFT-C"`, `"Mod4-v"`, `"Ctrl-Return"`, `"Ctrl-space"`) need `sequence.capitalize()`. These two lines are an unrequested behavior change beyond the bug (C3.3) that breaks parity with `xside.c`.

### Blocker B2-R2 (SECURITY EDGE-CASE GAP): Dropping `XK.XK_Shift_L <= keysym <= XK.XK_Hyper_R` allows modifier keysyms when XKB/xmodmap clears a modifier slot

- **Location:** `qubesadmin/tools/qvm_start_daemon.py:76-89`
- **Mechanism & empirical proof:**
  - Round 1 requested rejecting **both** standard X11 modifier keysyms (`XK.XK_Shift_L <= keysym <= XK.XK_Hyper_R`, `0xFFE1..0xFFEE`) **and** keycodes in `display.get_modifier_mapping()` (for `Num_Lock` `0xFF7F` and custom Xmodmap modifiers).
  - Round 2 omitted the `XK_Shift_L..XK_Hyper_R` range check and relied solely on `display.get_modifier_mapping()`.
  - Empirically verified under `xvfb-run`: when a user's XKB/xmodmap configuration clears the `Lock` or `Mod4` modifier mapping (common on Linux/Qubes setups, e.g., `setxkbmap -option caps:none` or `xmodmap -e 'clear lock'`), `validator_key_sequence()` returns **`True`** for `"Ctrl-Caps_Lock"`, `"Ctrl-Super_L"`, `"Ctrl-Super_R"`, and `"Ctrl-Hyper_L"`.

### Required Fix for Repo B (Zero Line Growth - Same 24 Changed Non-Test Lines)
Replace lines 76-78 of `qubesadmin/tools/qvm_start_daemon.py`:
```python
    keysym = XK.string_to_keysym(sequence)
    if keysym == X.NoSymbol or XK.XK_Shift_L <= keysym <= XK.XK_Hyper_R:
        return False
```
Keep the existing `display.get_modifier_mapping()` check right below it so `Num_Lock` (`0xFF7F`) and custom Xmodmap modifiers stay rejected too. This deletes the `sequence.capitalize()` regression, restores the `XK_Shift_L..XK_Hyper_R` guard, short-circuits before opening an X11 `Display()` on invalid/standard-modifier keysyms, and keeps the diff at the exact same 24 changed non-test lines (`+20/-4`). Add `"Ctrl-return"` (and optionally `"Ctrl-escape"`) to the rejected list in `test_073_key_sequence_requires_modifier`, re-verify 3-arm tests, `pylint`, `mypy`, and `style-check`, and re-export `patches-client/`.

---

## 5. Strict Removal-Only Shape Review (C5.5 Five Questions)

### Repo A (`QubesOS/qubes-core-admin`, `HEAD^{tree}` `76818c3f0e8c14f3730132d7dd4c5509501c3923`) - Shape Verdict: **`ship`**
1. **Smallest change fixing the symptom:** Yes. `qubes/ext/gui.py` adds +48 lines: `import qubes.vm.adminvm`, the 13-feature `PROTECTED_FEATURES` tuple (17 lines), `on_property_set_or_reset` (13 lines), and `on_feature_set_or_remove` (16 lines). `WARN size: 48` is justified by the explicit 13-feature tuple (avoiding prefix over-blocking of `gui`/`gui-emulated`/`gui-videoram-*`) and the two minimal permission handlers.
2. **Owner of state & duplication:** `qubes.ext.gui.GUI` is the single owner of `guivm` and GUI feature policy. No logic is duplicated across files; error text and handler structure match `qubes/ext/admin.py` verbatim.
3. **Existing helpers/fixtures reused:** Reuses `@qubes.ext.handler`, `qubes.vm.adminvm.AdminVM`, `qubes.exc.PermissionDenied`, and `qubes/tests/ext_gui.py` (`qubes.tests.QubesTestCase`) matching `TC_70_Gui` and `TC_71_GUIVM`.
4. **Hunks/branches/tests to delete:** None in production code. *(Non-blocking 1-line nit in tests: `dest = mock.MagicMock()` at `qubes/tests/ext_gui.py:250` inside `test_004_guivm_property_denied` is unused; harmless and does not block `SHIP`, can be dropped if Commit 2 is ever touched again.)*
5. **Changes beyond the bug:** None.

### Repo B (`QubesOS/qubes-core-admin-client`, `HEAD^{tree}` `a0d759560c2a26a25973c213a8421555084363fa`) - Shape Verdict: **`shrink`** (due to `sequence.capitalize()` lines 77-78)
1. **Smallest change fixing the symptom:** Almost — the Round-1 `retrieve_gui_daemon_options()` bloat and `serialize_gui_daemon_options()` churn are completely gone (`+20/-4`, 24 changed non-test lines, `style-check --kind shape` `0 failures, 0 warnings`), and `test_074_invalid_int_feature` cleanly reuses `self.run_common_args()`. However, lines 77-78 (`if keysym == X.NoSymbol: keysym = XK.string_to_keysym(sequence.capitalize())`) are unnecessary and introduce the `xside.c` `XStringToKeysym` regression (Blocker B1-R2).
2. **Owner of state & duplication:** `validator_key_sequence()` and `retrieve_gui_daemon_options()` in `qubesadmin/tools/qvm_start_daemon.py` are the single owners; zero duplicated logic remains.
3. **Existing helpers/fixtures reused:** Reuses the existing invalid-feature log/`notify-send` path in `retrieve_gui_daemon_options()` and `self.run_common_args()` in `test_074_invalid_int_feature`.
4. **Hunks/branches/tests to delete:** Delete the `sequence.capitalize()` fallback at `qubesadmin/tools/qvm_start_daemon.py:77-78` (replacing with the `keysym == X.NoSymbol or XK.XK_Shift_L <= keysym <= XK.XK_Hyper_R` early return for Blocker B2-R2).
5. **Changes beyond the bug:** Case-insensitive keysym capitalizing (`sequence.capitalize()`) is outside the bug and breaks parity with `qubes-guid` (`xside.c:4999`).

---

## 6. Round 3 Sign-Off Scope

- **Repo A (`QubesOS/qubes-core-admin`):** Ready to **`SHIP`** as-is at `68e56019c624cdef77911c5354a78c484d4abe22` (`HEAD^{tree}` `76818c3f0e8c14f3730132d7dd4c5509501c3923`). No changes required unless optionally dropping unused `dest = mock.MagicMock()` at `qubes/tests/ext_gui.py:250` (if changed, re-export `patches-admin/` and re-verify).
- **Repo B (`QubesOS/qubes-core-admin-client`):** Replace `qubesadmin/tools/qvm_start_daemon.py:77-78` with `if keysym == X.NoSymbol or XK.XK_Shift_L <= keysym <= XK.XK_Hyper_R: return False`, add `"Ctrl-return"` to the rejected cases in `test_073_key_sequence_requires_modifier`, re-run 3-arm tests / `pylint` / `mypy` / `style-check`, and re-export `patches-client/`.
