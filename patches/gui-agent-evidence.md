# qubes-gui-agent-linux: first-pass test evidence

The first-pass Linux GUI agent patch hardens how the agent reads window properties, clipboard data, QubesDB values and PulseAudio commands. Unit and regression tests used stubs on the lab host, not a running Qubes OS system.

## Patch status

[`qubes-gui-agent-linux.patch`](qubes-gui-agent-linux.patch) was neither changed nor retested in the second review pass on 30 November 2026. It still applied to upstream with `git am` on 30 November 2026 ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)). None of its fixes is among the pull requests listed in [docs/submissions.md](../docs/submissions.md) on 18 December 2026.

The patch covers findings 1 to 8 and 9c, 9e, 9f, 9g, 9h, 9i and 9j of the first-pass [source report](../audit/phase1/gui-agent.md). Findings 9a, 9b and 9d are not addressed.

The base is `main` at upstream HEAD `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`. The fix is commit `bda9677380cfc605e45c97f5b4a9c770110491ca` on `fix/security-hardening`, by the author `faycalbaklouti <faycalbaklouti@users.noreply.github.com>` with the trailer `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. The patch has 71271 bytes and was made with `git format-patch -1`. `git apply --check` succeeds on `main`.

The lab host ran the Ubuntu cloud kernel 7.0.0-1018 on x86_64, with gcc 13.3.0, pytest 7.4.4, PipeWire 1.0.5 and PulseAudio 16.1. The external headers came from `qubes-gui-common` `f8237f6` (protocol and tray definitions), `qubes-core-vchan-xen` `6a629c8` (`libvchan.h`) and `qubes-core-qubesdb/include`.

The raw logs, `pre-*.log` and `post-check.log`, stayed on the lab host and are not in this repository.

## How the tests work

`tests/` holds one target, `make -C tests check`:

- `test-vmside.c`, `test-pw-module.c` and `test-pulse-sink.c` `#include` the real `vmside.c`, `qubes-pw-module.c` and `module-vchan-sink.c`. They replace only the Xlib calls on the tested paths, the vchan transport and QubesDB with recording stubs. They build with `-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`. Each case runs in a forked child, so one sanitizer report fails only that case. ASan exits with 99 and UBSan with 98, which keeps them apart from the expected `errx(1)`. The Xlib stub hands out property buffers sized exactly as Xlib does: `n+1` bytes for format 8, and `n*sizeof(long)+1` for format 32.
- `pulse-pointer-arith.o` compiles `module-vchan-sink.c` with `-Wpointer-arith -Werror`.
- `test_icon_sender.py` and `test_set_monitor_layout.py` are pytest suites. The second runs the real script with stub `xrandr` and `cvt` on `PATH`. `sh -n` and `bash -n` check the syntax of the script.

The run before the fix uses the same test sources against `git archive main`, with `SRC=<pristine tree> BASELINE=1`. `BASELINE=1` compiles out only the three cases that call helpers the fix adds: `clipboard_expiry_boundary`, `configured_domid_is_used` and `queued_commands_sent_when_ring_drains`.

To reproduce:

```sh
cd /srv/qubes-lab/repos/qubes-gui-agent-linux
make -C tests check                                   # post-fix
git archive main | tar -x -C /tmp/prefix
make -C tests SRC=/tmp/prefix BASELINE=1 BUILD=build-prefix \
    build-prefix/test-vmside build-prefix/test-pw-module build-prefix/test-pulse-sink
make -C tests SRC=/tmp/prefix check-py
```

## Results

| Suite | Before the fix (`main`) | After the fix (`bda9677`) |
|---|---|---|
| `test-vmside` (ASan and UBSan) | 17 FAIL, 8 PASS | 26 PASS |
| `test-pw-module` (ASan and UBSan) | 6 FAIL, 3 PASS | 10 PASS |
| `test-pulse-sink` (ASan and UBSan) | 1 FAIL (abort: blocking send) | 2 PASS |
| `-Wpointer-arith -Werror` compile | error at `module-vchan-sink.c:393` | builds |
| pytest (`icon-sender`, `qubes-set-monitor-layout`) | 9 failed, 2 passed | 11 passed |
| `sh -n` and `bash -n` of the monitor layout script | n/a | pass |
| `make -C tests check` | n/a | exit 0, 49 passed, 0 failed |

The cases that pass before the fix are positive controls, such as a well-formed property or a valid layout, and they pass in both runs.

All changed sources also compile with their production flags. `vmside.c` and `encoding.c` build with `-Wall -Wextra -Werror -Wmissing-prototypes -Wstrict-prototypes -Wold-style-declaration -Wold-style-definition`. The PipeWire module builds with the flags from `pipewire/Makefile`, and `module-vchan-sink.c` with those from `pulse/Makefile`. `icon-sender` passes `py_compile`.

## Each finding

### 1 (HIGH): window flags buffer

Fix: `handle_window_flags`: only ATOM/format 32 is read; `nitems` is capped at `MAX_WM_STATE_ITEMS` (10); the buffer is `MAX_WM_STATE_ITEMS + 3`. Regression tests: `wm_flags_format8_property_ignored`, `wm_flags_ten_atoms_plus_three_flags`, `wm_flags_no_property`, `wm_flags_unset_removes_atom`. Before the fix: `heap-buffer-overflow vmside.c:2701 in handle_window_flags`; `vmside.c:2720:23: runtime error: index 12 out of bounds for type 'Atom [12]'`. After the fix: PASS.

### 2: property format checks

Fix: `is_long_property()` (type match and format 32) checked before indexing in `send_window_state`, the TARGETS reply, the dock `_XEMBED_INFO` read and the property-change `_XEMBED_INFO` read. Regression tests: `window_state_format8_ignored`, `targets_format8_falls_back_to_string`, `dock_xembed_info_format8_ignored` (+3 positive controls). Before the fix: `heap-buffer-overflow vmside.c:1022 in send_window_state`, `:1269 in handle_targets_list`, `:1690 in process_xevent_message`. After the fix: PASS.

### 3: selection requests before a paste

Fix: Selection request refused (`property = None`) when `clipboard_data == NULL` or the selection is not PRIMARY/CLIPBOARD. Regression tests: `tray_selection_before_paste_refused`, `clipboard_before_paste_refused_with_wipe`, `tray_selection_after_paste_refused`, `primary_after_paste_served`. Before the fix: `encoding.c:114:12: runtime error: load of null pointer`; tray selection served clipboard data. After the fix: PASS.

### 4: clipboard length

Fix: `errx` when `len > MAX_CLIPBOARD_BUFFER_SIZE`, before `malloc(len + 1)`. Regression tests: `clipboard_len_uint32_max_rejected`, `clipboard_len_2gib_rejected`, `clipboard_len_over_max_rejected`, `clipboard_len_max_accepted`. Before the fix: `SEGV vmside.c:2642 in handle_clipboard_data` (0xFFFFFFFF); 0x80000000 and max+1 accepted (exit 0, expected 1). After the fix: PASS (clean exit 1 with `invalid MSG_CLIPBOARD_DATA length`).

### 5: QubesDB watch after unload

Fix: `impl_decref` removes `qdb_watch_source` from the main loop and calls `qdb_close()`; `add_qdb_cb` clears `.loop` on failure. Regression tests: `qdb_watch_removed_on_unload`. Before the fix: `heap-use-after-free qubes-pw-module.c:947 in qdb_cb`, freed in `impl_decref` (`:792`). After the fix: PASS.

### 6: domain ID parsing

Fix: `init_peer_domain()` stores the configured XID; `get_domid_from_props`/`_qdb` return `parse_number`'s code; empty input is rejected. This also fixes the `(res = add_qdb_cb(...) != 0)` precedence bug in the moved block. Regression tests: `props_domid_trailing_junk`, `props_domid_empty`, `props_domid_out_of_range`, `parse_number_rejects_empty`, `qdb_domid_trailing_junk`, `configured_domid_is_used`. Before the fix: `"7x"`, `""` and `"99999999999"` gave 0, i.e. domain 0 (dom0), instead of `-EINVAL`/`-ERANGE`. After the fix: PASS.

### 7: PulseAudio commands on a full ring

Fix: PulseAudio control commands are sent only when `libvchan_buffer_space()` has room; otherwise the latest per-device command is kept and sent from `thread_func()`. Regression tests: `state_change_on_full_ring_does_not_block`, `queued_commands_sent_when_ring_drains`. Before the fix: `libvchan_send would block: ring full`, abort (signal 6). After the fix: PASS.

### 8: clipboard wipe timer

Fix: Wipe timer and last-access stamps use `CLOCK_MONOTONIC` (`clipboard_clock_ms()`, `clipboard_expired()`). Regression tests: `wipe_applies_to_currenttime_request`, `fresh_paste_not_wiped_by_stale_event_time`, `clipboard_expiry_boundary` (59999 / 60000 / 60001 ms). Before the fix: A `CurrentTime` request was served 61 s old data; a fresh paste was wiped immediately because of a stale X timestamp. After the fix: PASS.

### 9c: UTF-8 F4 sequences and pointer arithmetic

Fix: `encoding.c`: `total_size = 4` for 0xF4; `module-vchan-sink.c`: `(char *) p +`. Regression tests: `utf8_f4_sequences`; `pulse-pointer-arith.o`. Before the fix: `F4 80 80 80` rejected; `-Werror=pointer-arith` at `:393`. After the fix: PASS / builds.

### 9e: `_XEMBED_INFO` on docked windows

Fix: `_XEMBED_INFO` handled only on docked windows; `ret == Success`, format 32, `unsigned long` read. Regression tests: `xembed_mapped_maps_docked_window`, `xembed_unmapped_unmaps_docked_window`, `xembed_change_ignored_on_normal_window`. Before the fix: Docked windows never mapped or unmapped (dead branch). After the fix: PASS.

### 9f: `_NET_WM_STATE_HIDDEN`

Fix: `SUPPORTED_ATOMS 7`, so `_NET_WM_STATE_HIDDEN` is advertised and no longer overwritten. No runtime tests (see Limits).

### 9g: abandoned INCR transfer

Fix: `handle_clipboard_req` drops an unfinished INCR transfer. Regression tests: `clipboard_req_resets_abandoned_incr`. Before the fix: `incr_active` stayed true. After the fix: PASS.

### 9h: window icons

Fix: `_NET_WM_ICON` length validation, legacy mask pixel index (`width`, and defined in the 8-bit branch), per-window error containment, `log.exception('failed to send icons')`. Regression tests: 7 pytest cases in `test_icon_sender.py`. Before the fix: `IndexError`, truncated icon emitted, `struct.error`, `UnboundLocalError: 'pixel'`, `IndexError` on non-square 1-bit mask, `TypeError: Logger.exception() missing ... 'msg'`. After the fix: 8 passed.

### 9i: PipeWire card

Fix: `data_source.card = u->card`. No runtime tests (see Limits). The patched code builds.

### 9j: monitor layout script

Fix: Numeric validation of `w h x y` (and of `w_mm h_mm` before use); arguments built with `set -- "$@"` and passed as `xrandr "$@"`; `grep -qwF -- "$mode_name"`. Regression tests: `test_glob_in_field_not_expanded`, `test_non_numeric_line_ignored`, `test_valid_layout`; `sh -n`, `bash -n`. Before the fix: `*` in a field expanded to a file name in the cwd; `QBabcx1080` passed to `xrandr --newmode`. After the fix: 3 passed.

## Limits

- 9f and 9i have no runtime test. 9f lives in `mkghandles()`, which needs a live X server and the socket of the Xorg driver. 9i lives in `pa__init()`, which needs a running PulseAudio core. Both are one-token fixes, checked by review and by compiling.
- Finding 7: the paths for PulseAudio before 12 (`sink_process_msg` and `source_process_msg` with `SET_STATE`) got the same `send_ctrl_cmd()` change. They are not compiled against the headers of PA 16.1, and they are untested.
- The lab tests stubbed Xlib, vchan and QubesDB. They did not run on the Qubes OS 4.3.2 VM.
- The secondary suggestions of the report for finding 4 (`read_data` and `write_data` taking `size_t`, and a bound on `wd_msg_len`) are not part of this change.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
