# Independent Cross-Family Code & Removal-Only Shape Review (Round 2): W7-1-01 (`QubesOS/qubes-gui-daemon`)

Reviewer: Gemini 4 Neon (read-only cross-family review; target repo untouched)
Date: 2026-12-28
Verdict: **SHIP** (shape verdict: `ship` on tree `8ef8e0af5a793b502a78eabbf32694080daa19d0`, and `ship` on Commit-1-only tree `7125faa6445c6252431863fa0071dc4be33c6854`)

## 1. Audited Tree and Commit Metadata

- Repository: `/work/repo` (clean working tree, `git status --porcelain` empty, `git diff --check origin/main HEAD` clean)
- Branch: `fix/keymap-notify-keystroke-leak` (2 commits ahead of `origin/main`)
- Base (`origin/main`): `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`
- Commit 1 (production fix only): `7d6bf1ff55b2d78c0d2ebcf6a26727f3b56151f7`
  - Subject: `xside: send only held modifiers in MSG_KEYMAP_NOTIFY` (52 chars)
  - Files: `gui-daemon/xside.c` (+67 / -28, 95 changed lines; 79 ignoring whitespace; zero test files)
  - Tree (`git rev-parse 7d6bf1ff55b2d78c0d2ebcf6a26727f3b56151f7^{tree}`): `7125faa6445c6252431863fa0071dc4be33c6854`
  - Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`
  - Trailers: zero `Co-authored-by`, zero `Signed-off-by`
- Commit 2 (tests only): `5af77b969986bf3e03af52ba9c1546d624912494`
  - Subject: `xside: test which keys qubes-guid reports to a qube` (51 chars)
  - Files: `qubesguidaemon/tests/keymap_harness.c` (+120), `qubesguidaemon/tests/test_keymap_notify.py` (+107); zero production files
  - Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`
  - Trailers: zero `Co-authored-by`, zero `Signed-off-by`
- Reviewed `HEAD` (`git rev-parse HEAD`): `5af77b969986bf3e03af52ba9c1546d624912494`
- **Reviewed tree (`git rev-parse HEAD^{tree}`):** `8ef8e0af5a793b502a78eabbf32694080daa19d0`
- Exported patch parity: `git am` of `patches/0001-xside-send-only-held-modifiers-in-MSG_KEYMAP_NOTIFY.patch` onto `origin/main` reproduces exact tree `7125faa6445c6252431863fa0071dc4be33c6854`, and `git am` of `patches/0002-xside-test-which-keys-qubes-guid-reports-to-a-qube.patch` reproduces exact tree `8ef8e0af5a793b502a78eabbf32694080daa19d0`. Zero `Co-authored-by` or `Signed-off-by` in either patch file.
- Binary parity: `bins/qubes-guid-patched` (`af56600488f2656b2298c3c701ddd3e2acb56c8de7a6602a95445aff15a4bba1`) matches an independent Fedora 41 Commit 1 build bit-for-bit (`.text` `19db10e4044fa6f984010ea6bfe7b89b6e65e6e2f675d80ef482e8c8bcea249d`, `.rodata` `b455d49b2b52d39b0189aef9ac3791a4e558d26d2102771b15d9f4840d84f32c`, `0` `objdump -d` instruction diffs; `sha256sum -c bins/SHA256SUMS` OK).

## 2. Verification of Round-1 Findings (B1-B3 and Non-Blocking 1-5)

1. **B1 (`FocusOut(NotifyGrab)` premature release in `process_xevent_core`) - RESOLVED.**
   - The 3-line `FocusOut` hunk in `process_xevent_core()` is deleted; `process_xevent_core()` is identical to `origin/main`.
   - `process_xevent_focus()` (`gui-daemon/xside.c:2570-2607`) is now the single owner of core focus events: it returns early on `ev->mode != NotifyNormal && ev->mode != NotifyWhileGrabbed` (ignoring `NotifyGrab` and `NotifyUngrab`), looks up the window via `check_nonmanaged_window(g, ev->window)`, sends `MSG_KEYMAP_NOTIFY` (only on `FocusIn && ev->mode == NotifyNormal`) and `MSG_FOCUS` when `vm_window != NULL`, and calls `release_keys_on_focus_loss(g)` once at the end when `ev->type == FocusOut` (covering destroyed focused windows as well, since `FocusChangeMask` is only selected on VM windows created by `mkwindow()`).
   - Verified empirically: `test_005_release_once_after_focus_out_when_events_are_read_late` passes on `HEAD` and fails on Round-1 Commit 1 (`880d9ce0`) with the exact premature-`keymap` B1 trace; our independent `EBUF=20` probe (`events_max_delay = 20` ms) emits `MSG keymap: []`, `MSG focus in win=1`, `MSG press 64(Alt_L)`, `MSG focus out win=1`, `MSG keymap: []` (`premature_alt=0`, `final_guest_down=0`); and real `xfwm4 4.18.0-4.fc41` flows A (live), B (busy/batched), and C (`EBUF=20`) all emit a single empty `keymap` after `focus out`.

2. **B2 (Stateless `EnterNotify` zero-keymap and held-key / focus-loss handling without stuck keys) - RESOLVED AND RE-VERIFIED.**
   - `process_xevent_crossing()` (`gui-daemon/xside.c:2525-2550`) no longer calls `XQueryKeymap()` or sends `MSG_KEYMAP_NOTIFY`.
   - Unfocused `EnterNotify` leak check: our independent probe swept an unfocused override-redirect qube window over the pointer twice while holding `p`, `a`, `s`, `w`, `Shift_L`, and `F1` in another window: `HEAD` emitted `0` `MSG_KEYMAP_NOTIFY` messages (`0` of 256 bits leaked; `enters=2 keymap_msgs=0 keymap_bits=0 nonmod_bits=0`), whereas `origin/main` leaked `33(p) 38(a) 39(s) 50(Shift_L) 67(F1)` (`5` bits leaked on a single `EnterNotify`).
   - Grabbed-keyboard leak check: `FocusIn(NotifyWhileGrabbed)` sends only `MSG_FOCUS`, `EnterNotify(focus=1)` sends no keymap, and `FocusIn(NotifyUngrab)` is ignored (`test_001` passes on `HEAD`, fails on `origin/main`).
   - Normal typing, modifier sync, focus switching, and `#366` unstick check: verified across `vm1 -> vm2 -> other -> vm1 -> other`, mouse focus switching, `Alt+Tab` under real `xfwm4`, dynamic `XSetModifierMapping` (`MappingNotify`), keycode `207` (`NoSymbol`, bit 7 of byte 25), unmapped focused window, destroyed focused window (`RevertToNone`, `RevertToParent`, and under `xfwm4`), and `XEMBED_FOCUS_IN`/`XEMBED_FOCUS_OUT`. All non-modifier bits in `MSG_KEYMAP_NOTIFY` were `0`, `premature_alt` was `0`, and `final_guest_down` was `0` with zero stuck keys.

3. **B3 (Commit split, identity, trailers, exported patch parity) - RESOLVED AND RE-VERIFIED.**
   - Commit 1 (`7d6bf1ff`) touches only `gui-daemon/xside.c`; Commit 2 (`5af77b96`) adds only `qubesguidaemon/tests/keymap_harness.c` and `qubesguidaemon/tests/test_keymap_notify.py`.
   - Both commits carry author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, with zero `Co-authored-by` and zero `Signed-off-by` trailers in both commits and exported patches.
   - `git am` of `patches/0001-*.patch` and `patches/0002-*.patch` onto `origin/main` matches `7125faa6445c6252431863fa0071dc4be33c6854` and `8ef8e0af5a793b502a78eabbf32694080daa19d0` exactly.

4. **Round-1 Non-Blocking Items 1-4 - ALL RESOLVED.**
   - Item 1 (`release_keys_on_focus_loss()` inaccurate comment): deleted from `release_keys_on_focus_loss()`; accurate ordering note placed at the `process_xevent_focus()` call site (`gui-daemon/xside.c:2602-2604`).
   - Item 2 (`down` zero-initialization): `char down[32] = { 0 };` at `gui-daemon/xside.c:2493`.
   - Item 3 (`keymap_harness.c` `NULL` `key_name()` UB and `kc = 8` loop start): `key_name()` returns `name ? name : "NoSymbol"` (`keymap_harness.c:27-29`), and `fake_write_message()` loops `kc = 0; kc < 256` (`keymap_harness.c:42`). Tested with keycode `207` (`NoSymbol`) under ASan/UBSan with zero reports.
   - Item 4 (`test_keymap_notify.py` skip guards, sanitizer decoupling, explicit `PKGS`, `-D_GNU_SOURCE`, batched `+` events): skips cleanly when `xvfb-run`, `gcc`, or `pkg-config` is missing (verified 6/6 skipped with `PATH=/nonexistent`) or `.pc` files are missing (verified skipped on host); `CFLAGS` controls sanitizers instead of hardcoding `-fsanitize`; explicit `PKGS` matches `gui-daemon/Makefile` plus `xtst` and `VCHAN_PKG`; `-D_GNU_SOURCE` added; `+` prefix added and tested in `test_005`; significant test lines are `120` (within the `style-check` WARN limit, 0 failures).

5. **Round-1 Non-Blocking Item 5 (External Pre-Submission Gate, outside this tree).**
   - Live Qubes OS 4.3 dom0 testing against a real Linux AppVM and an HVM stubdomain guest (`LIVE-CHECKS.md` rows 1-12, `qubes-gui-daemon.md` section 3, `qubes-code-quality` C4.4) remains owed before upstream PR submission. This is an external runtime gate and does not require any further code changes to tree `8ef8e0af5a793b502a78eabbf32694080daa19d0`.

## 3. Removal-Only Shape Review (C5.5)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. Stopping `MSG_KEYMAP_NOTIFY` on `EnterNotify`, forwarding only held modifier keycodes on ungrabbed `FocusIn(NotifyNormal)` and `XEMBED_FOCUS_IN` through one stateless helper (`send_keymap_notify`), and sending an empty keymap once focus leaves all windows of the qube (`release_keys_on_focus_loss`) is the smallest sound fix that closes both the unfocused hover leak and the grabbed-keyboard leak without regressing `#366` unstick or `xfwm4` `Alt+Tab`. The Round-1 redundant dispatcher hunk in `process_xevent_core()` is gone; the diff does only what is required.

2. **Owner of the state and every place in the diff computing, filtering, or scheduling the same thing:**
   - `send_keymap_notify()` (`gui-daemon/xside.c:2486-2506`): sole owner of `XGetModifierMapping()`, `XQueryKeymap()`, modifier bitmask filtering, and `MSG_KEYMAP_NOTIFY` transmission (replaces 3 inline `XQueryKeymap()` blocks on `origin/main` with 1).
   - `release_keys_on_focus_loss()` (`gui-daemon/xside.c:2512-2520`): sole owner of the `XGetInputFocus()` + `list_lookup(g->wid2windowdata, focus)` focus-loss check.
   - `process_xevent_focus()` (`gui-daemon/xside.c:2570-2607`): sole owner of core `FocusIn`/`FocusOut` mode filtering (`NotifyNormal`/`NotifyWhileGrabbed`), calling `send_keymap_notify(g, true)` at `:2591` and `release_keys_on_focus_loss(g)` at `:2606`.
   - `process_xevent_xembed()` (`gui-daemon/xside.c:2984-3016`): separate XEMBED client-message handler, calling `send_keymap_notify(g, true)` at `:3006` and `release_keys_on_focus_loss(g)` at `:3014`.
   - No duplicated logic exists anywhere in the diff (`hdr.window = vm_window->remote_winid;` at `xside.c:2593` is pre-existing code moved under `if (vm_window)`, 11 occurrences on both base and head).

3. **Existing helpers, constants, and fixtures reused (and what was searched):**
   - Reuses `check_nonmanaged_window()` (`gui-daemon/xside.c:814`), `list_lookup(g->wid2windowdata, ...)`, `struct msg_keymap_notify`, `write_message()`, `NotifyNormal`, `NotifyWhileGrabbed`, `XEMBED_FOCUS_IN`, and `XEMBED_FOCUS_OUT`.
   - Searched the repository for `KeymapNotify`, `KeymapStateMask`, `XQueryKeymap`, `MSG_KEYMAP_NOTIFY`, `XGetModifierMapping`, `XGetInputFocus`, `XSelectInput`, `FocusChangeMask`, `CHECK_NONMANAGED_WINDOW`, `handle_destroy`, `handle_unmap`, `process_xevent`, and `qubesguidaemon/tests/` (`test_mic.py` mocks `qubesd` audio QubesDB only; no C unit-test harness exists on `origin/main`).

4. **Hunks, branches, comments, and tests to delete:**
   - Production commit (`7d6bf1ff`): **none**. Every hunk, branch, and comment in `gui-daemon/xside.c` is necessary and accurate.
   - Test commit (`5af77b96`): cleanly isolated as Commit 2; no hunks need deletion if the judge includes it in the PR, or the judge may drop Commit 2 wholesale (pushing Commit-1 tree `7125faa6445c6252431863fa0071dc4be33c6854` and keeping the C harness in the audit proof repo per `qubes-gui-daemon.md` section 3).

5. **Changes beyond the bug:**
   - Zero wire-protocol, `xside.h`, config-default, packaging (`rpm_spec/`, `debian/`, `archlinux/`, `setup.py`), or existing-test changes.
   - Documented behavioral consequences directly implied by removing unfocused `EnterNotify` keymaps and ordinary-key sync remain accurately recorded in `SUMMARY-R2.md` item 5 (key released during a grab returning to the same qube window; ordinary keys released on same-qube window switch while modifiers remain synced; stubdomain HVM agents no longer press held modifiers on unfocused hover; `events_max_delay > 0` reads modifiers/focus when buffered focus events drain; `PointerRoot` triggers focus-loss release on same-qube switch followed by modifier restore on `FocusIn`).

## 4. Independent Verification Results (Isolated Clones of `HEAD`)

| Check | Command / Environment | Result |
|---|---|---|
| `style-check` Commit 1 message | `style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon` (extracted from `git show -s --format=%B 7d6bf1ff`) | PASS (`0 failures, 0 warnings`; subject 52 chars) |
| `style-check` Commit 2 message | `style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon` (extracted from `git show -s --format=%B 5af77b96`) | PASS (`0 failures, 0 warnings`; subject 51 chars) |
| `style-check` branch shape (`origin/main..HEAD`) | `style-check --kind shape --repo QubesOS/qubes-gui-daemon --git repo --base origin/main` | PASS (`0 failures, 3 warnings`: `size` 95, `test-ratio` 120:36, pre-existing `same-stmt` `xside.c:2593`; tree `8ef8e0af5a793b502a78eabbf32694080daa19d0`; all 3 warnings explained in `LANE-NOTE-R2.md`) |
| `style-check` Commit 1 shape | `style-check --kind shape --repo QubesOS/qubes-gui-daemon --git clone-c1 --base 04fa479d` | PASS (`0 failures, 2 warnings`; tree `7125faa6445c6252431863fa0071dc4be33c6854`) |
| Commit 1 Fedora 41 build & binary parity | `localhost/qubes-f41-guid-keymap:f41`, `make -C gui-daemon all BACKEND_VMM=xen` (`-Wall -Wextra -Werror -Werror=missing-prototypes`) | PASS (`0` warnings; bit-for-bit match with `bins/qubes-guid-patched`, SHA-256 `af56600488f2656b2298c3c701ddd3e2acb56c8de7a6602a95445aff15a4bba1`, `0` `objdump -d` diffs; `./qubes-guid --help` OK) |
| Full Fedora 41 RPM build (`rpmbuild -bb`) | `localhost/rv3gd3-f41:latest` with `qubes-gui-common` headers, `rpm_spec/gui-daemon.spec.in` at `HEAD` (`4.4.0-1.qbs4.3`) | PASS (`rc=0`; all 8 RPMs built including `qubes-gui-daemon`, `qubes-gui-dom0`, `qubes-audio-daemon`, `qubes-audio-dom0`, `qubes-gui-daemon-selinux`; `%files` clean, `qubesguidaemon/tests` not packaged) |
| Unit tests on `HEAD` (default + ASan/UBSan + `-Wall -Wextra -Werror`) | `localhost/qubes-f41-guid-keymap:f41`, `CFLAGS="-Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all"`, `unittest discover -p test_keymap_notify.py` | PASS (6/6 ok without CFLAGS; 6/6 ok with ASan/UBSan + `-Werror`; 0 sanitizer reports) |
| Three-arm failure checks (`origin/main` + tests; reverted Commit 1 + tests) | `localhost/qubes-f41-guid-keymap:f41` under ASan/UBSan | FAIL as expected (6/6 fail on both arms; `origin/main` leaks `keymap e s c` on `EnterNotify`) |
| Round-1 B1 regression check (`880d9ce0` + Commit 2 tests) | `localhost/qubes-f41-guid-keymap:f41` under ASan/UBSan | FAIL as expected (5/6 pass, `test_005` fails with `['keymap', 'focus in', 'press Alt_L', 'keymap', 'focus out', 'keymap']`) |
| Independent hostile Xvfb + simulated guest-keymap probes (ASan/UBSan) | `localhost/qubes-f41-guid-keymap-wm:f41`, custom `hostile_probe.c` against isolated `HEAD` and `origin/main` | PASS: `HEAD` unfocused `EnterNotify` = `0` keymap msgs / `0` leaked bits (`origin/main` leaked 5 bits); normal typing + focus switching (`vm1`/`vm2`/`other`) = `0` stuck keys, `0` non-mod bits; dynamic `XSetModifierMapping` + keycode 207 (`NoSymbol`) PASS; `EBUF=20` batched `Alt+Tab` = `0` premature releases, `0` stuck keys; unmap & `RevertToParent` destroy = `0` stuck keys |
| Real `xfwm4 4.18.0-4.fc41` flows (A-F + mouse focus/typing/`Alt+Tab`/destroy) | `localhost/qubes-f41-guid-keymap-wm:f41` under ASan/UBSan (`-Wall -Wextra -Werror`) | PASS: flows A, B, C all emit `enter 0, keymap, focus in, press Alt_L, leave 1, enter 1, focus out, keymap` (single release after `focus out`, zero premature release); flows D, E, F clean; mouse focus switch, typing, `Alt+Tab`, and destroy-under-WM leave `0` stuck keys and `0` sanitizer errors |
| Existing Python suite + skip guard + CI `black` lint | Host, `PYTHONPATH=/work/repos/qubes-core-admin:.`, `PATH=/nonexistent`, `black -l80 --check --diff qubesguidaemon` | PASS (9/9 `test_mic` ok, `TestKeymapNotify` skipped cleanly for missing `.pc` and missing tools; 5 Python files clean under `black -l80`) |
| Exported patch parity (`git am`) & target repo integrity | Isolated clone `git am` + `git -C repo status --porcelain` | PASS (exact tree matches `7125faa6...` and `8ef8e0af...`; target repo untouched) |
