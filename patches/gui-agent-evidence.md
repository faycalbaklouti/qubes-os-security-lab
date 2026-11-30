# qubes-gui-agent-linux: defensive fixes and regression evidence

> **Second review pass (30 November 2026):** `qubes-gui-agent-linux.patch` is unchanged in the second pass and was not re-tested in it; it still applies to current upstream with `git am` ([`git am` check](../verification/adversarial-review/second-pass/patch-evidence/git-am-check.log)).

| Item | Value |
|---|---|
| Repository | `/srv/qubes-lab/repos/qubes-gui-agent-linux` |
| Base (`main`, upstream HEAD) | `2ff799ab85421dcbb34a2983c8c4e23dd611fc28` |
| Fix commit (`fix/security-hardening`) | `bda9677380cfc605e45c97f5b4a9c770110491ca` |
| Author / trailer | `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>` |
| Patch | `/srv/qubes-lab/patches/qubes-gui-agent-linux.patch` (71271 bytes, `git format-patch -1`; `git apply --check` succeeds on `main`) |
| Source report | `/srv/qubes-lab/reports/phase1/gui-agent.md` |
| Host / toolchain | AWS lab host <redacted-ip>, Linux 7.0.0-1018-aws x86_64, gcc 13.3.0, pytest 7.4.4, PipeWire 1.0.5, PulseAudio 16.1 |
| External headers | `qubes-gui-common` `f8237f6` (protocol + tray defs), `qubes-core-vchan-xen` `6a629c8` (`libvchan.h`), `qubes-core-qubesdb/include` |
| Raw logs | `/srv/qubes-lab/build/gui-agent-logs/{pre-*.log,post-check.log}` |

Scope is report findings 1-8 and 9c, 9e, 9f, 9g, 9h, 9i, 9j. Findings 9a, 9b and 9d are not addressed.

## How the tests work

`tests/` holds one `make -C tests check` target:

- `test-vmside.c`, `test-pw-module.c` and `test-pulse-sink.c` `#include` the real `vmside.c`, `qubes-pw-module.c` and `module-vchan-sink.c`. They replace only Xlib calls on the tested paths, the vchan transport and QubesDB with recording stubs. They build with `-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`. Each case runs in a forked child, so one sanitizer report fails only that case. ASan exits with 99 and UBSan with 98, which keeps them distinct from the expected `errx(1)`. The Xlib stub hands out property buffers sized exactly as Xlib does: `n+1` bytes for format 8, `n*sizeof(long)+1` for format 32.
- `pulse-pointer-arith.o` compiles `module-vchan-sink.c` with `-Wpointer-arith -Werror`.
- `test_icon_sender.py` and `test_set_monitor_layout.py` are pytest suites. The latter runs the real script with stub `xrandr`/`cvt` on `PATH`. `sh -n` and `bash -n` check the script's syntax.
- **Pre-fix run:** the same test sources run against `git archive main` using `SRC=<pristine tree> BASELINE=1`. `BASELINE=1` compiles out only the three cases that call helpers the fix adds: `clipboard_expiry_boundary`, `configured_domid_is_used` and `queued_commands_sent_when_ring_drains`. Every other case is identical in both runs.

Reproduce:

```sh
cd /srv/qubes-lab/repos/qubes-gui-agent-linux
make -C tests check                                   # post-fix
git archive main | tar -x -C /tmp/prefix
make -C tests SRC=/tmp/prefix BASELINE=1 BUILD=build-prefix \
    build-prefix/test-vmside build-prefix/test-pw-module build-prefix/test-pulse-sink
make -C tests SRC=/tmp/prefix check-py
```

## Results summary

| Suite | Pre-fix (`main`) | Post-fix (`bda9677`) |
|---|---|---|
| `test-vmside` (ASan+UBSan) | 17 FAIL / 8 PASS | 26 PASS |
| `test-pw-module` (ASan+UBSan) | 6 FAIL / 3 PASS | 10 PASS |
| `test-pulse-sink` (ASan+UBSan) | 1 FAIL (abort: blocking send) | 2 PASS |
| `-Wpointer-arith -Werror` compile | error at `module-vchan-sink.c:393` | builds |
| pytest (`icon-sender`, `qubes-set-monitor-layout`) | 9 failed / 2 passed | 11 passed |
| `sh -n` / `bash -n` monitor layout script | n/a | pass |
| `make -C tests check` | n/a | exit 0, 49 passed, 0 failed |

Pre-fix cases that pass are positive controls, such as a well-formed property or a valid layout; they pass both before and after.

All changed sources also compile with their production flags. `vmside.c` and `encoding.c` build with `-Wall -Wextra -Werror -Wmissing-prototypes -Wstrict-prototypes -Wold-style-declaration -Wold-style-definition`. The PipeWire module builds with the flags from `pipewire/Makefile`, `module-vchan-sink.c` with those from `pulse/Makefile`, and `icon-sender` passes `py_compile`.

## Per finding

| # | Fix | Regression test(s) | Pre-fix evidence | Post |
|---|---|---|---|---|
| 1 HIGH | `handle_window_flags`: only ATOM/format 32 is read; `nitems` is capped at `MAX_WM_STATE_ITEMS` (10); the buffer is `MAX_WM_STATE_ITEMS + 3` | `wm_flags_format8_property_ignored`, `wm_flags_ten_atoms_plus_three_flags`, `wm_flags_no_property`, `wm_flags_unset_removes_atom` | `heap-buffer-overflow vmside.c:2701 in handle_window_flags`; `vmside.c:2720:23: runtime error: index 12 out of bounds for type 'Atom [12]'` | PASS |
| 2 | `is_long_property()` (type match and format 32) checked before indexing in `send_window_state`, the TARGETS reply, the dock `_XEMBED_INFO` read and the property-change `_XEMBED_INFO` read | `window_state_format8_ignored`, `targets_format8_falls_back_to_string`, `dock_xembed_info_format8_ignored` (+3 positive controls) | `heap-buffer-overflow vmside.c:1022 in send_window_state`, `:1269 in handle_targets_list`, `:1690 in process_xevent_message` | PASS |
| 3 | Selection request refused (`property = None`) when `clipboard_data == NULL` or the selection is not PRIMARY/CLIPBOARD | `tray_selection_before_paste_refused`, `clipboard_before_paste_refused_with_wipe`, `tray_selection_after_paste_refused`, `primary_after_paste_served` | `encoding.c:114:12: runtime error: load of null pointer`; tray selection served clipboard data | PASS |
| 4 | `errx` when `len > MAX_CLIPBOARD_BUFFER_SIZE`, before `malloc(len + 1)` | `clipboard_len_uint32_max_rejected`, `clipboard_len_2gib_rejected`, `clipboard_len_over_max_rejected`, `clipboard_len_max_accepted` | `SEGV vmside.c:2642 in handle_clipboard_data` (0xFFFFFFFF); 0x80000000 and max+1 accepted (exit 0, expected 1) | PASS (clean exit 1 with `invalid MSG_CLIPBOARD_DATA length`) |
| 5 | `impl_decref` removes `qdb_watch_source` from the main loop and calls `qdb_close()`; `add_qdb_cb` clears `.loop` on failure | `qdb_watch_removed_on_unload` | `heap-use-after-free qubes-pw-module.c:947 in qdb_cb`, freed in `impl_decref` (`:792`) | PASS |
| 6 | `init_peer_domain()` stores the configured XID; `get_domid_from_props`/`_qdb` return `parse_number`'s code; empty input is rejected. This also fixes the `(res = add_qdb_cb(...) != 0)` precedence bug in the moved block | `props_domid_trailing_junk`, `props_domid_empty`, `props_domid_out_of_range`, `parse_number_rejects_empty`, `qdb_domid_trailing_junk`, `configured_domid_is_used` | `"7x"`, `""` and `"99999999999"` gave 0, i.e. domain 0 (dom0), instead of `-EINVAL`/`-ERANGE` | PASS |
| 7 | PulseAudio control commands are sent only when `libvchan_buffer_space()` has room; otherwise the latest per-device command is kept and sent from `thread_func()` | `state_change_on_full_ring_does_not_block`, `queued_commands_sent_when_ring_drains` | `libvchan_send would block: ring full`, abort (signal 6) | PASS |
| 8 | Wipe timer and last-access stamps use `CLOCK_MONOTONIC` (`clipboard_clock_ms()`, `clipboard_expired()`) | `wipe_applies_to_currenttime_request`, `fresh_paste_not_wiped_by_stale_event_time`, `clipboard_expiry_boundary` (59999 / 60000 / 60001 ms) | A `CurrentTime` request was served 61 s old data; a fresh paste was wiped immediately because of a stale X timestamp | PASS |
| 9c | `encoding.c`: `total_size = 4` for 0xF4; `module-vchan-sink.c`: `(char *) p +` | `utf8_f4_sequences`; `pulse-pointer-arith.o` | `F4 80 80 80` rejected; `-Werror=pointer-arith` at `:393` | PASS / builds |
| 9e | `_XEMBED_INFO` handled only on docked windows; `ret == Success`, format 32, `unsigned long` read | `xembed_mapped_maps_docked_window`, `xembed_unmapped_unmaps_docked_window`, `xembed_change_ignored_on_normal_window` | Docked windows never mapped or unmapped (dead branch) | PASS |
| 9f | `SUPPORTED_ATOMS 7`, so `_NET_WM_STATE_HIDDEN` is advertised and no longer overwritten | none at runtime (see limitations) | n/a | n/a |
| 9g | `handle_clipboard_req` drops an unfinished INCR transfer | `clipboard_req_resets_abandoned_incr` | `incr_active` stayed true | PASS |
| 9h | `_NET_WM_ICON` length validation, legacy mask pixel index (`width`, and defined in the 8-bit branch), per-window error containment, `log.exception('failed to send icons')` | 7 pytest cases in `test_icon_sender.py` | `IndexError`, truncated icon emitted, `struct.error`, `UnboundLocalError: 'pixel'`, `IndexError` on non-square 1-bit mask, `TypeError: Logger.exception() missing ... 'msg'` | 8 passed |
| 9i | `data_source.card = u->card` | none at runtime (see limitations) | n/a | builds |
| 9j | Numeric validation of `w h x y` (and of `w_mm h_mm` before use); arguments built with `set -- "$@"` and passed as `xrandr "$@"`; `grep -qwF -- "$mode_name"` | `test_glob_in_field_not_expanded`, `test_non_numeric_line_ignored`, `test_valid_layout`; `sh -n`, `bash -n` | `*` in a field expanded to a file name in the cwd; `QBabcx1080` passed to `xrandr --newmode` | 3 passed |

## Limitations

- **9f** and **9i** have no runtime test. 9f lives in `mkghandles()`, which needs a live X server and the Xorg driver socket. 9i lives in `pa__init()`, which needs a running PulseAudio core. Both are one-token fixes, checked by review and by compiling.
- **#7:** the PulseAudio < 12 paths (`sink_process_msg`/`source_process_msg` `SET_STATE`) got the same `send_ctrl_cmd()` change. They are not compiled against PA 16.1 headers and are untested.
- These are unit and regression tests with stubbed Xlib/vchan/QubesDB, built on the lab host. They were not exercised on the running Qubes OS 4.3.2 VM.
- The report's secondary suggestions for #4 (`read_data`/`write_data` taking `size_t`, bounding `wd_msg_len`) are not part of this change.
