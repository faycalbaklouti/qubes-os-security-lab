> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Clipboard](../../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

# qubes-gui-daemon: phase 1 reliability and boundary review

Repo `/srv/qubes-lab/repos/qubes-gui-daemon` @ `9d1dc96` (4.4.0); paths are relative to it. All C and Python sources were read in full; the files cited in F1-F8 are identical to upstream `main`.

**Verdict: no CRITICAL or HIGH defect.** No memory corruption reachable from a VM was found; message framing, size arithmetic and string sanitising hold (last section). Confirmed: 4 MEDIUM (availability, clipboard integrity), 4 LOW.

QSB view: F2 is the one candidate, because it breaks the rule that the global clipboard changes only on a user's copy key. F1, F3 and F4 are denial of service only. F5-F8 have no security impact in a default setup.

Evidence: F1-F6 were reproduced by running the cited functions unmodified in scratch harnesses (stubbed vchan/X; F4 against a live Xorg). F7 and F8 are code traces.

Coverage, identical for every finding: the only tests are `qubesguidaemon/tests/test_mic.py` (9 cases, `mic.py` only). No C tests, none for `icon-receiver`; `.gitlab-ci.yml` only builds packages and lints `qubesguidaemon`.

## F1 - MEDIUM - Memory leak, unbounded and VM-driven (MSG_CLIPBOARD_DATA)
```c
// gui-daemon/xside.c
1374: if (clipboard_file_xevent_time - g->clipboard_xevent_time < (1UL<<31)) {
1377: inter_appviewer_lock(g, 0);
1380: return;
```
Root cause: this "other clipboard operation" exit skips `free(untrusted_data)` (allocated at 1345) and leaves `clipboard_requested` set; the image twin frees (1493). After one user secure-copy on the qube, the agent can reply with an empty message (1363-1368 stores the request's own timestamp, flag stays set); every later message of 1..`clipboard_buffer_size` bytes (default 64000) then lands here. Harness: 100 messages leave 100 blocks, 6.4 MB.
Impact: a compromised qube, once the user has pressed the copy key in one of its windows, can exhaust the memory of dom0 (or the GUI domain) at vchan speed. Availability only; nothing is disclosed.
Coverage: none.
Fix: one `out:` label that frees the buffer and clears the flag. Test: handler linked with a stub `read_data`; request, empty reply, 100 data messages; live allocations must return to baseline.

## F2 - MEDIUM - Logic error: a secure-copy request never expires and its freshness check can be bypassed
```c
// gui-daemon/xside.c
1032: metadata.xevent_timestamp = g->clipboard_xevent_time;
1363: if (metadata.sent_size == 0) {
1367: clear_clipboard(&metadata);
1368: return;
1370: inter_appviewer_lock(g, 1);
1761: g->clipboard_xevent_time = ev->time;
```
Root cause: (a) `clipboard_requested` is cleared only at 1409; the oversized (1357-1361), empty (1363-1368) and discard (1374-1380) exits and the image twins (1483-1496) keep the request open. (b) The oversized and empty exits call `clear_clipboard()` before the lock (1370) and without the timestamp check, so a stale reply wipes a newer clipboard from another qube. (c) The paste helpers (1032, 1122, 1272) stamp the cleared clipboard with the pasting daemon's last *copy* time (set only by the copy key, 1761), so after any paste the stored time moves backwards and 1374/1491 accept a request that predates it. Harness: A gets a copy key at t=1000 and stays silent; B copies at 2000; C pastes at 3000; A's late reply becomes the global clipboard and the next paste, with no new copy, delivers it. `Time` is 64-bit, so the wrap handling promised at 1372 does not work either.
Impact: a compromised qube that was once a copy source can erase what another qube has just copied and, after any paste, plant its own data, so a later paste key with no new copy delivers attacker-chosen content to another qube (the `qubes.ClipboardPaste` policy still applies). It cannot read another qube's clipboard.
Coverage: none.
Fix: clear the flag on every exit; lock and check the timestamp before `clear_clipboard()`; pass the paste keypress time into the three helpers; expire a request after a few seconds of `CLOCK_MONOTONIC`. Test: the sequence above, asserting the clipboard stays empty; a stub `flock` asserting the lock is held at every truncate.

## F3 - MEDIUM - Boundary mismatch: pasting an image above ~10 MB exits the destination GUI daemon
```c
// gui-daemon/xside.c
1822: write_data(g->vchan, data, len);
// gui-common/double-buffer.c
34: #define BUFFER_SIZE_MAX 10000000
54: if ((unsigned)size > BUFFER_SIZE_MAX) {
58: exit(1);
```
Root cause: `len` may reach `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (67108864; default limit 33554432, set at 4841; values from `qubes-gui-protocol.h`, not in the lab checkout), but `write_data()` always goes through the double buffer, capped at 10000000 (also 63). The source qube chooses the size. Harness with the real `double-buffer.c` and `txrx-vchan.c`: 1580x1580 queues; 1581x1581 and 2560x1440 reach `exit(1)`. By then 1812 has cleared the clipboard, and the inter-daemon lock (1783) is held while `system("xmessage ...")` (56) runs.
Impact: pasting an image above about 2.5 megapixels (a 1440p screenshot) makes the destination qube lose all its windows, and the copy is gone. A malicious source qube can pick the size, but the user must copy and paste. One qube's GUI, availability only.
Coverage: none.
Fix: `_Static_assert(BUFFER_SIZE_MAX >= MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 64)` or send in chunks; check the size before clearing the clipboard and show an error instead of exiting. Test: stub vchan; write the maximum size and the 9991808 +/- 1 boundary; expect no exit and a full drain.

## F4 - MEDIUM - Boundary error: a 2048x2048 icon kills the icon receiver for all qubes
```python
# window-icon-updater/icon-receiver
308: ICON_MAXSIZE, ICON_MAXSIZE)
331: len(icon_property_data) // BYTES_PER_PIXEL,
434: if isinstance(e, xcb.ConnectionException):
436: sys.exit(1)
```
Root cause: `ICON_MAXSIZE` is 2048 (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:46`), so an accepted icon becomes a ChangeProperty of 6 + 2 + 2048x2048 = 4194312 request units, above the X server maximum of 4194303. libxcb then closes the connection for good and `main()` exits on that exception. Any qube may call the service (`window-icon-updater/qubes.WindowIconUpdater.policy:1`). Reproduced with the real `set_icon_for_window()` (324) against Xorg: 2048x2047 succeeds, 2048x2048 raises `ConnectionException` and every later request fails.
Impact: any qube, with no user interaction, stops window-icon updates for every qube until the receiver is started again. Cosmetic only.
Coverage: none.
Fix: in `retrieve_icon_for_window()` raise `ValueError` when `width*height + 8 > self.conn.get_maximum_request_length()`; only the offending client is dropped. Test: mocked `conn` with maximum 4194303; 2048x2048 raises and sends nothing, 2048x2047 sends one request.

## F5 - LOW - String parsing: metadata parser rejects legal qube names containing '.', and leaks a FILE per failure
```c
// gui-daemon/xside.c
920: if (sscanf(line, "\"%[A-Za-z0-9_-]\":%[\"A-Za-z0-9_-]", key, value) != 2) {
922: return false;
```
Root cause: '.' is legal in qube names (`qubes-core-admin/qubes/vm/__init__.py:79`, `qubes-linux-utils/qrexec-lib/qube-name.c:28`) but absent from the value scanset, so `"vmname":"a.b"` fails the quote check and returns at 933. All four error returns (914, 922, 933, 943) skip `fclose(file)` (978). Harness: 0 of 50 loads succeed, 50 descriptors leaked.
Impact: only where a qube name contains '.': while that qube is the last clipboard writer, each paste leaks two descriptors, the timestamp reads as 0 (switching off the check in F2) and its images cannot be pasted.
Coverage: none.
Fix: `"\"%255[A-Za-z0-9_-]\":%255[\"A-Za-z0-9_.-]"` and one exit path with `fclose`. Test: save/load round trip for `a.b-c_d` and a 31-character name; descriptor count unchanged after 100 loads of a corrupt file.

## F6 - LOW - Heap buffer overflow on trusted input: `-p NAME=c:...`
```c
// gui-daemon/xside.c
4586: long *value_c;
4594: value_c = malloc(nelements * 4);
4602: value_c[i] = strtoul(value_tok, NULL, 0);
```
Root cause: 4 bytes are allocated per element, 8 are written (and read by Xlib for format 32). A guard-page harness faults on the first element; with glibc's slack, real corruption starts at 4 elements.
Impact: none by default. Only the dom0 command line reaches it, and `qvm-start-daemon` passes just an `s:` property (`qubes-core-admin-client/qubesadmin/tools/qvm_start_daemon.py:650`).
Coverage: none.
Fix: `malloc(nelements * sizeof(*value_c))`. Test: parse `c:1,2,3,4` under ASan and assert the values.

## F7 - LOW - NULL dereference and stale state in pacat-simple-vchan reconnect paths
```c
// pulse/pacat-simple-vchan.c
131: u->play_stream = NULL;
435: process_playback_data(u, u->play_stream, pa_stream_writable_size(u->play_stream));
1057: return 1;
1322: if (setup_control(&u) < 0) {
```
Root cause: `pulseaudio_reconnect()` (125) drops both streams but leaves the vchan watchers registered, so a vchan event before the new stream is ready passes NULL to libpulse (435, 487), and 802 later adds a second watcher. Separately, `setup_control()` reports failure as 1, which the `< 0` test never sees, and `control_cleanup()` (1060-1076) frees pointers without clearing them, so a failing re-setup after `goto main` (1397) frees them again at 1038-1039.
Impact: after a dom0 sound-server restart or a QubesDB failure, a qube with active audio can lose its audio proxy. No cross-qube effect.
Coverage: none.
Fix: free and NULL both io events on reconnect, return early from callbacks when the stream is NULL, return -1, NULL the pointers in `control_cleanup()`. Test: drive the callbacks through a fake `pa_mainloop_api` with stub libpulse/qdb under ASan.

## F8 - LOW - Three logic slips in window handling
```c
// gui-daemon/xside.c
2108: (y < 0 && w + h <= 0)) {
2802: return;
3231: XDeleteProperty(g->display, vm_window->local_winid,
```
Root cause: 2108 tests `w + h` where `y + h` is meant, so a window entirely above the screen is never treated as off-screen (fails restrictive). 2802 sits inside `if (g->log_level > 0)` (2800): at log level 0 a failed property read is processed as "no state flags" and a spurious MSG_WINDOW_FLAGS goes to the VM. 3231 deletes WM_TRANSIENT_FOR on the window being destroyed instead of `iter_window`, leaving that hint pointing at a dead XID.
Impact: display correctness only.
Coverage: none.
Fix: `y + h`; move the `return` out of the log check; use `iter_window->local_winid`. Test: table test for the off-screen predicate; Xlib-stub tests for the window argument and for "no message written".

## Static-analysis triage (`reports/static/qubes-gui-daemon`)
| Warning | Verdict |
|---|---|
| cppcheck `png.c:93` `%ld` with size_t | True, cosmetic; use `%zu` |
| `xside.c:545` (2) `%lu` with int | False positive: cppcheck miscounts positional `%1$lu` arguments; all five are `unsigned long` |
| `xside.c:884-890`, `1335`, `2054`, `2250`, `2322`, `3198` (16) `%d` with unsigned | True, cosmetic: every value stays below 2^31; use `%u` |
| `xside.c:4321` `%zd` with size_t | True, cosmetic |
| `xside.c:920` sscanf without width | No overflow: `fgets` caps the line at 255 characters, both targets hold 256. The statement does carry F5 |
| `pacat-simple-vchan.c:391`, `398` void pointer arithmetic | True, portability only (GNU extension) |
| `bandit.txt` "No issues identified" | Listing is severity-filtered; its metrics count 3 LOW. A re-run shows B404 `mic.py:24` (exception import) and B101 `mic.py:128`, `167` (asserts on dom0-internal identity). All dismissed |

## Checked and sound, plus notes that are not findings
- `CHECK_LEN` (3970-3975) and the per-type minimum lengths hold; `num_mfn*4096` against `w*h*4+off` (4043) and the grant-ref sizes (4065, 4145) cannot overflow (maximum 16384x6144x4 = 402653184).
- `validate_utf8_char` does not over-read; lead byte 0xF4 (3337) never sets `total_size`, so U+100000 and above become `_` (fails closed).
- `system()` strings (4387, 5304) and `strcpy(metadata.vmname, ...)` carry only the name validated at 4707-4711.
- `png.c`: no reachable defect. The size check (72) follows the full decode (63) of a dom0-owned file; the `static` buffer (18) is freed twice (122) only on a second failing call, and `load_png` runs once.
- `shmoverride.c`: nothing VM-reachable. Latent (trace only): a failed init sets `shm_args = NULL` (597) but keeps `global_buf` (504), so a later `fstat`/`mmap` on a gntdev descriptor dereferences NULL (427, 194); the check at 575 is inverted.
- Trusted input only: a non-string `trayicon_mode` or `window_background_color` dereferences NULL (4973, 4978); `restart_guid()` returns after a failed `execv` (5112-5113); a WM-set height above 6144 (2283) trips the assert at 2497.
- `watch-screen-layout-changes.c`: the blocked SIGTERM and ignored SIGCHLD (29-32) are inherited by the exec'd helper (87).
