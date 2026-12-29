# Independent Cross-Family Code & Removal-Only Shape Review (`cross-family code review`)

- **Finding:** `this finding` (`[sec:mid]`)
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`)
- **Writer:** Claude Sonnet 5.6 / Claude Sonnet 5.5
- **Date:** 2026-12-29
- **Overall verdict:** **`ship`** (zero blocking defects across all three repositories and four exported patches)

---

## 1. `QubesOS/qubes-app-linux-input-proxy`

- **Base:** `7d6ceb87f1b25bdff97811a91fc508f9fe783544`
- **HEAD:** `2ae3e78637592f458ccf57d54955b9026882d903`
- **Exact tree hash:** `51a3585ebcb42ba08e2194218319039a4223d854`
- **Verdict:** **`ship`**

### Commit 1 (`6500f71da2999994e7084b5182a4b2ddc0a21e9b`, tree `c38a5917577b2c42512562f0037917e7bc20af72`)
`Restrict --keyboard to key codes` (`src/input-proxy-receiver.c`, +10/-2)

- **Flag-order independence:** Verified mathematically in `parse_options()` and in `input-proxy-proof/verify_input_proxy.log`. Replacing `memset(opt->caps.keybit, 0xff, ...)` with `LONG_SET_BIT(opt->caps.keybit, i)` ensures `case 'm'`, `case 'k'`, and `case 't'` only OR bits into `evbit`/`keybit` and write disjoint `relbit`/`ledbit`/`absbit` fields. `-k -m` and `-m -k` produce identical 599-code sets (`0x1-0xff`, `0x110-0x117`, `0x160-0x21f`, `0x230-0x2bf`), `-k -t` and `-t -k` produce identical 610-code sets, and all permutations of `-m -k -t` produce 615 codes.
- **Exhaustive `KEY_*` / `BTN_*` verification:** Audited the loop predicate `KEY_ESC <= i < BTN_TRIGGER_HAPPY` excluding `[BTN_MISC, KEY_OK)` (`0x100..0x15f`) and `[BTN_DPAD_UP, KEY_ALS_TOGGLE)` (`0x220..0x22f`) against both:
  - Host `/usr/include/linux/input-event-codes.h` (521 `KEY_*`, 119 `BTN_*`): **0** real `KEY_*` constants excluded (only `KEY_RESERVED=0x0`, `KEY_MAX=0x2ff`, `KEY_CNT=0x300`); **0** `BTN_*` constants allowed under `-k`.
  - Upstream `input-event-codes.linux-master.h` (527 `KEY_*`, 123 `BTN_*`): **0** real `KEY_*` constants excluded (only `KEY_RESERVED`, `KEY_MAX`, `KEY_CNT`); **0** `BTN_*` constants allowed under `-k`, including newer kernel `BTN_GRIPL..BTN_GRIPR2` (`0x224..0x227`) and `BTN_TRIGGER_HAPPY1..40` (`0x2c0..0x2e7`).
  - All standard, function (`KEY_F13..F24`), consumer/media (`KEY_VOLUMEUP`, `KEY_MUTE`, `KEY_PLAYPAUSE`, `KEY_MICMUTE`, `KEY_OK`, `KEY_INFO`, `KEY_MEDIA_REPEAT`), ALS (`KEY_ALS_TOGGLE`), macro (`KEY_MACRO1..30`), dictation, and LCD menu key codes are preserved (591 codes in `-k`).
- **Build & style:** Independently compiled Commit 1 and Commit 2 in scratch archives using both `make -C src` and strict `cc -g -Wall -Wextra -Werror -O2 -std=gnu99`: exit `0`, zero warnings. Formatting matches `qubes-app-linux-input-proxy.md`: 4-space indentation, 0 tabs, K&R braces, max column 73 (<= 79), `git diff --check` clean, concise comment explaining why.
- **Identity, trailers, and patch fidelity:** Author/committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, zero `Signed-off-by:` or `Co-authored-by:` trailers. Exported patch `0001-Restrict-keyboard-to-key-codes.patch` matches commit diff byte-for-byte (1333 bytes).

### Commit 2 (`2ae3e78637592f458ccf57d54955b9026882d903`, tree `51a3585ebcb42ba08e2194218319039a4223d854`)
`Add test for keyboards sending non-mouse buttons` (`qubesinputproxy/tests.py`, +24/-0)

- Cleanly separated from the fix commit (C4.7) and placed directly inside `TC_00_InputProxy` reusing existing fixtures (`mouse_events`, `keyboard_events`, `allow_service`, `setUpDevice`, `find_device_and_start_listener`, `emit_click`, `assertNoEvent`, `assertEvent`).
- Matches existing file style: single quotes throughout, with double quotes only on the docstring and `self.assertNoEvent(msg=...)` matching existing lines 352, 376, and 528 of `qubesinputproxy/tests.py`. Max column 77, 0 tabs, `git diff --check` clean.
- Verified in `input-proxy-proof/integration-test.log`: fails on base (`AssertionError: Received unexpected ['RawButtonPress', '-11', {}] event: buttons other than mouse should be denied`, with 3 Xorg UBSan index `-11` OOB reports) and passes on patched (`Ran 8 tests, OK (skipped=1)`, 0 UBSan reports, with `BTN_LEFT` and `KEY_A` verified working).
- Exported patch `0002-Add-test-for-keyboards-sending-non-mouse-buttons.patch` matches commit diff byte-for-byte (1552 bytes). Zero `Signed-off-by:` or `Co-authored-by:` trailers.
- Sequentially applying `0001` then `0002` onto base `7d6ceb87f1b2` via `git apply --check` / `git apply` succeeds cleanly and reconstructs exact tree `51a3585ebcb42ba08e2194218319039a4223d854`.

### Additional Proof Logs Verified
- `input-proxy-proof/make.log`: `make -C src` exit `0`, warning-free.
- `input-proxy-proof/verify_input_proxy.log`: 47/47 checks pass on patched; 8/47 fail on base when expecting patched behavior.
- `input-proxy-proof/e2e-chain.log`: Real Linux 6.8 + udev 255 + libinput 1.25.0 forwards `BTN_0`, `BTN_9`, `0x10a`, and `BTN_GEAR_UP` as `POINTER_BUTTON` on base; patched blocks all 9 tested non-mouse `BTN_*` codes while preserving `KEY_VOLUMEUP`, `KEY_MICMUTE`, `BTN_RIGHT`, and `BTN_TASK`.
- `input-proxy-proof/fuzzer.log`: 20,000 libFuzzer runs exit `0` both on the repository harness and with `optind = 0` reset.
- `live-qubes-4.3.2.log`: Live Qubes OS 4.3.2 dom0 (KSM=0, `qubes-input-proxy-receiver-1.0.46-1.fc41`, `xorg-x11-drv-libinput-1.4.0-3.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `libinput-1.27.1-1.fc41`) forwards `BTN_0 (256)` and `BTN_TRIGGER_HAPPY1 (704)` as `POINTER_BUTTON` before the fix and blocks both after while keeping `BTN_LEFT`, `BTN_MIDDLE`, `BTN_TASK`, `KEY_A`, and `KEY_VOLUMEUP` working. The trailing `RECEIVER STDERR: free(): invalid pointer` on exit was independently traced to a pre-existing base bug on `7d6ceb87f1b2` (`src/input-proxy-receiver.c:545` sets `opt->name = optarg;` and line `618` calls `free(opt.name);` when `-n` is used), unrelated to this patch.

### Removal-Only Shape Review (`51a3585ebcb42ba08e2194218319039a4223d854`)
1. **Smallest change that fixes the symptom; does the diff do only that?** Yes. One 6-line allow-list loop in `parse_options()` `case 'k'` (+10/-2 lines) and one 24-line regression test in `TC_00_InputProxy` directly fix the bug and prove it.
2. **Owner of the state and every place doing the same thing:** `parse_options()` (`src/input-proxy-receiver.c:471-569`) is the sole owner of `opt->caps.keybit` initialization; `receive_and_validate_caps()` (`:129`) ANDs remote capabilities once, and `validate_and_forward_event()` (`:338`) checks `opt->caps.keybit` once. Full repository search (`src/`, `qubes-rpc/`, `fuzz/`) found zero duplication (1 place on base, 1 place on head).
3. **Existing helper, constant, or fixture reused (and what was searched):** Searched all tracked files in `src/`, `qubes-rpc/`, `fuzz/`, and `qubesinputproxy/`. Reuses `LONG_SET_BIT()`, standard `<linux/input.h>` constants (`KEY_ESC`, `BTN_MISC`, `KEY_OK`, `BTN_DPAD_UP`, `KEY_ALS_TOGGLE`, `BTN_TRIGGER_HAPPY`), and existing `TC_00_InputProxy` helpers and event lists.
4. **Hunks, branches, or tests to delete:** None.
5. **Changes beyond the bug:** None. Blocking `BTN_TRIGGER_HAPPY1-40` and `KEY_RESERVED` under `--keyboard` is inherent to allowing only key codes and is disclosed in Commit 1's body. No packaging, `version`, or changelog edits exist.

### `style-check` Output (`qubes-app-linux-input-proxy`)
- `--kind shape`: **0 failures, 0 warnings** (`tree: 51a3585ebcb42ba08e2194218319039a4223d854`, 12 changed non-test lines, 16 test code lines for 5 non-test lines).
- `--kind commit-msg` Commit 1: **0 failures, 2 warnings** (benign false-positive `S11 dash_semicolon` matches on `--mouse` at line 6 and `--tablet` at line 11).
- `--kind commit-msg` Commit 2: **0 failures, 0 warnings**.

---

## 2. Upstream X.Org RFC Patches

### 2a. `xf86-input-libinput`
- **Base:** `4079b5e14090837b920af2c72f116690d82af851` (`master`)
- **Commit:** `9193cbc4edc9eddde8600cd09c1921e5d4dfab07`
- **Exact tree hash:** `c386ecb06fee87726384f4aeb5d4f93584e48acc`
- **Diff:** `src/draglock.c` +1/-1, `src/xf86libinput.c` +2/-1 (total +3/-2)
- **Verdict:** **`ship`**

- **`btn_linux2xorg()` (`src/xf86libinput.c:267`):** `button = b < BTN_SIDE ? 0 : 8 + b - BTN_SIDE;` eliminates unsigned underflow for `0x100..0x10a` (previously `-11..-1`) and accidental button `0..4` aliasing for unnamed codes `0x10b..0x10f`, while preserving `0`, `BTN_LEFT/MIDDLE/RIGHT` (`1/2/3`), `BTN_STYLUS/2/3` (`2/3/8`), and `>= BTN_SIDE` (`8..`). Checked all other callers (`xf86libinput_handle_tablet_button`, `xf86libinput_parse_scrollbutton_option`, `LibinputInitProperty` default scroll button): all behave safely with `0` for unmapped codes `< BTN_SIDE`.
- **`draglock_filter_button()` (`src/draglock.c:268`):** `if (*button <= 0 || *button > DRAGLOCK_MAX_BUTTONS) return 0;` guarantees `1 <= *button <= 32` before indexing 33-entry `lock_pair[]` and `lock_state[]` in `draglock_filter_meta()` / `draglock_filter_pair()`, passing higher valid X buttons (`33..255`, e.g., `BTN_GEAR_UP` = 70) through unchanged.
- **`xf86libinput_handle_button()` pre-check note:** No extra guard was added before `draglock_filter_button()`. Independently verified sound: for every 16-bit Linux evdev code (`0..0xffff`), `btn_linux2xorg()` produces `0..65268` (never negative), `draglock_filter_button()` guards `<= 0 || > 32`, drag lock can only substitute `0..31`, and the existing `if (button && button < 256)` drops `0` and `>= 256`. Omitting a redundant third check keeps the patch minimal.
- **Verification (`upstream-xorg/verify-libinput.log`):** Base fails 30/35 scenarios; only-mapping fails 20/35; only-draglock fails 10/35; patched passes 35/35; in-tree meson tests (`test-bezier`, `test-draglock`) pass 2/2 before and after.
- **Trailers, `Fixes:`, `style-check`, and `git apply --check`:**
  - Zero `Signed-off-by:` or `Co-authored-by:` trailers; RFC DCO takeover note and AI disclosure present below `---`.
  - Both `Fixes:` commits verified in git history (`a323e221a715`, `e3a888c3ab0f`).
  - Exported patch diff matches commit verbatim (820 bytes).
  - `git apply --check` exit `0` on `master` (`4079b5e14090`, reconstructed tree matches `c386ecb06fee87726384f4aeb5d4f93584e48acc`), on tag `xf86-input-libinput-1.5.0` (`bb0e302122d7`), and directly on unpacked `xf86-input-libinput-1.5.0.tar.xz`.
  - `style-check`: `--kind shape` 0 failures / 0 warnings; `--kind commit-msg` 0 failures / 2 warnings (upstream `Fixes:` colon syntax); `--kind mail` 0 failures / 5 warnings (benign disclosure length, verbatim UBSan quote, verbatim C diff semicolons).
- **Shape review (Q1–Q5):** Minimal 2-hunk fix (+3/-2) in the two exact owners (`btn_linux2xorg`, `draglock_filter_button`), reusing `BTN_SIDE` and `DRAGLOCK_MAX_BUTTONS`, zero hunks to delete, nothing beyond the bug. Verdict: **`ship`**.

### 2b. `xserver`
- **Base:** `a31bf55ce1db7f6b9a7797fe8484a68798dcc5e8` (`main`)
- **Commit:** `beca62fe8934f71b54d1696b6db2af47a1f6f00b`
- **Exact tree hash:** `d33b3ba84a9119ba38225dbfa72f3d22542e82a8`
- **Diff:** `dix/getevents.c` +1/-1
- **Verdict:** **`ship`**

- **`GetPointerEvents()` (`dix/getevents.c:1684`):** `BUG_RETURN_VAL(buttons < 0 || buttons >= MAX_BUTTONS, 0);` rejects negative button numbers identically to `>= MAX_BUTTONS` (`256`) before `UpdateFromMaster`, `fill_pointer_events`, `set_button_down`, `mieq`, or `UpdateDeviceState` touch button arrays, while preserving `buttons == 0` required by `MotionNotify` (`QueuePointerEvents(..., MotionNotify, 0, ...)`).
- **Verification (`upstream-xorg/verify-xserver.log`):** Base Xorg 21.1.23 ASan+UBSan fails 3/6 scenarios (`-11` and `-1` trigger UBSan OOB index on `CARD8 [256]` in `mi/mieq.c:374` and `Xi/exevents.c:953` and deliver negative buttons; `-1000` triggers ASan `heap-buffer-overflow` in `set_button_down()` `dix/getevents.c:98` crashing Xorg); patched passes 6/6 (`-11`, `-1`, `-1000` rejected with `BUG: triggered 'if (buttons < 0 || buttons >= 256)'`; buttons `0`, `1`, `256` preserve expected behavior).
- **Trailers, `Fixes:`, `style-check`, and `git apply --check`:**
  - Zero `Signed-off-by:` or `Co-authored-by:` trailers; RFC DCO takeover note, DGA scope note, and AI disclosure present below `---`.
  - `Fixes:` commit `87ca80a71969` (`"dix: prevent a driver from initializing or submitting buttons > MAX_BUTTONS"`) verified verbatim in git history.
  - Exported patch diff matches commit verbatim (418 bytes).
  - `git apply --check` exit `0` on `main` (`a31bf55ce1db`, reconstructed tree matches `d33b3ba84a9119ba38225dbfa72f3d22542e82a8`) and exit `0` on tag `xorg-server-21.1.23` (`18879ff57c26`, Hunk #1 at line 1629, offset `-52`).
  - `style-check`: `--kind shape` 0 failures / 0 warnings; `--kind commit-msg` 0 failures / 1 warning (upstream `Fixes:` colon syntax); `--kind mail` 0 failures / 1 warning (benign disclosure sentence length).
- **Shape review (Q1–Q5):** Single-line extension of the existing `BUG_RETURN_VAL` guard in the exact owner (`GetPointerEvents()`), reusing `BUG_RETURN_VAL` and `MAX_BUTTONS`, zero hunks to delete, nothing beyond the bug. Verdict: **`ship`**.

---

## 3. Non-Blocking Notes for Orchestrator / Judge

1. **Signing & issue trailer (`qubes-app-linux-input-proxy`):** Both commits are currently unsigned and carry no `Fixes QubesOS/qubes-issues#N` line. The judge should add the issue reference to Commit 1 (which preserves exact tree hash `51a3585ebcb42ba08e2194218319039a4223d854`) and OpenPGP-sign both commits before pushing.
2. **Pre-existing `free(): invalid pointer` in `live-qubes-4.3.2.log`:** Caused by base `src/input-proxy-receiver.c:545,618` (`opt->name = optarg` + `free(opt.name)`) when `-n` is passed; unrelated to these patches.
3. **`summary.json` freshness vs `live-qubes-4.3.2.log`:** `summary.json` (04:58 UTC) predates `live-qubes-4.3.2.log` (05:01 UTC) and still states no Qubes OS 4.3.2 dom0 run occurred; live KSM=0 dom0 evidence for `input-proxy-receiver` is now present in `live-qubes-4.3.2.log`.
4. **DGA path & `draglock_set_pairs()` follow-ups:** Both are accurately disclosed in the RFC notes / `summary.json` and cleanly separated from `this finding`.
