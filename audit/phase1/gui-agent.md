> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [GUI agent](../../advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-gui-agent-in-qube-memory-safety.md).

# qubes-gui-agent-linux defensive review

Checkout `2ff799ab85421dcbb34a2983c8c4e23dd611fc28` (4.4.2); paths relative to `/srv/qubes-lab/repos/qubes-gui-agent-linux`. Source-confirmed only: nothing was built or run (host lacks `qubes-gui-protocol.h`, libvchan, PipeWire headers, Xvfb); Xlib and libvchan behaviour is cited from API contracts. All impact stays inside the qube.

**Coverage baseline:** no unit, regression or fuzz tests and no test target in the tree; `.gitlab-ci.yml` only includes external pipelines. "Coverage: none" means that.

## Static-analysis warnings

| Warning | Verdict |
|---|---|
| `gui-agent/vmside.c:88` preprocessorErrorDirective | Dismissed, tool setup: the protocol header is missing on the host. Side effect: cppcheck skipped all of `vmside.c` (findings 1-4, 8). |
| `pipewire/qubes-pw-module.c:889`, `:1221`, `:1288` incorrectStringBooleanError | Dismissed: intentional `cond && "text"` idiom labelling the `spa_assert_se` message. |
| `pulse/module-vchan-sink.c:393` arithOperationsOnVoidPointer | Confirmed, LOW portability: `p + u->memchunk_source.index` on `void *p` is a GNU extension, bytewise under GCC/Clang. Fix: `(char *)p +` as at `:347`. Test: `-Wpointer-arith -Werror`. |
| `xf86-video-dummy/src/dummy_driver.c:1193` invalidPrintfArgType_uint | Confirmed, LOW: `int i` printed with `%u`; `i` is a small non-negative index. Fix: `%d`. Test: `-Wformat-signedness -Werror`. |
| `bandit.txt` | Absent (inventory counts PY=0). `window-icon-updater/icon-sender` has no `.py` suffix and was not scanned; reviewed by hand (9h). |

## 1. `handle_window_flags` overruns a 12-slot stack array — HIGH | stack buffer overflow
`gui-agent/vmside.c:2684`, `:2693-2694`, `:2711`
```c
    Atom new_state_list[12];

    ret = XGetWindowProperty(g->display, winid, g->net_wm_state, 0, 10,
            False, XA_ATOM, &act_type, &act_fmt, &nitems, &bytesleft, (unsigned char**)&state_list);

        new_state_list[j++] = state_list[i];
```
Length 10 is in 32-bit units and `act_fmt` is never checked. `_NET_WM_STATE` is client-owned: as type ATOM with format 8 it yields up to 40 items, each read as an 8-byte `Atom` past the heap buffer and copied into 12 slots. Even at format 32, ten unrelated atoms plus the three flag atoms appended at `:2715-2720` make 13 writes. Runs on every `MSG_WINDOW_FLAGS` (sent at `qubes-gui-daemon/gui-daemon/xside.c:2840`); `qubes-gui` runs as root (`appvm-scripts/qubes-gui-agent.service:14`). **Coverage:** none. **Fix/test:** require `act_type == XA_ATOM && act_fmt == 32`, cap `nitems` at 10, size the array 10+3. Extract a pure `merge_wm_state()`; unit-test n=0, n=10 with three flags, n>10 rejected. ASan/Xvfb regression: format-8 property plus one flags message, agent survives.

## 2. Property format never checked before indexing as `long[]` — MEDIUM | heap out-of-bounds read
`gui-agent/vmside.c:1319-1320`, `:1268-1269`; same pattern `:1021-1022`, `:1689-1690`
```c
    if (ev->target == g->targets)
        handle_targets_list(g, data, len);

    for (i = 0; i < len; i++) {
        if (atoms[i] == g->utf8_string_atom)
```
`len` counts items in the property's own format. A selection owner answering TARGETS with a format-8 property makes the loop read 8×`len` bytes from a `len`+1 byte buffer; `len` is limited only by property size, so the read can leave the heap mapping. `send_window_state` and the tray-dock `((unsigned long*)data)[1]` repeat it on smaller buffers. **Coverage:** none. **Fix/test:** one helper returning `long` items only when type matches and `format == 32`, used at all three sites and in finding 1. Unit-test it with (type, format, nitems) triples; ASan/Xvfb regression with a format-8 TARGETS reply.

## 3. Selection request before the first paste dereferences NULL — MEDIUM | NULL dereference
`gui-agent/vmside.c:1507`, `:1550-1551`
```c
        g->clipboard_data[0] = '\x00';

        if (convert_style == XUTF8StringStyle &&
            !is_valid_clipboard_string_from_vm((unsigned char *)g->clipboard_data))
```
`clipboard_data` is NULL until the first `MSG_CLIPBOARD_DATA` (`:2144`), yet the agent owns the tray selection from startup (`:3081`) and the handler checks neither `req->selection` nor the pointer. A `UTF8_STRING` request reaches `encoding.c:114`, which reads `*untrusted_s`. With the wipe service on, `:1507` writes through NULL for any target, since `clipboard_last_access` starts at 0. **Coverage:** none. **Fix/test:** reply `property = None` unless the selection is PRIMARY/CLIPBOARD and data exists. Xvfb regression: convert the tray selection to `UTF8_STRING` right after start; expect refusal and a live agent.

## 4. `MSG_CLIPBOARD_DATA` length is unbounded, wraps and truncates — MEDIUM | integer overflow, missing bound
`gui-agent/vmside.c:2633-2634`, `:2641-2642`
```c
    // qubes_guid will not bother to send len==-1, really
    g->clipboard_data = malloc(len + 1);

    read_data(g->vchan, (char *) g->clipboard_data, len);
    g->clipboard_data[len] = 0;
```
`len` is the raw header field. At `UINT32_MAX`, `len + 1` wraps to 0 and `[len]` writes 4 GiB past the block. From 2^31 up, `read_data(..., int size)` (`txrx-vchan.c:71`) gets a negative size, reads nothing, leaves the buffer uninitialised and the payload unread, desynchronising the stream. The image path validates (`:2658`); text does not. The peer is the trusted GUI daemon, so this is robustness. `wd_msg_len` from the X-driver socket is narrowed the same way (`:693`, `:710`). **Coverage:** none. **Fix/test:** `errx` when `len > MAX_CLIPBOARD_BUFFER_SIZE`; make `read_data`/`write_data` take `size_t`; bound `wd_msg_len`. Mock-vchan unit test with lengths `0xFFFFFFFF`, `0x80000000`, max+1: clean exit, no allocation.

## 5. PipeWire: QubesDB watch outlives `impl` — MEDIUM | use-after-free, handle leak
`pipewire/qubes-pw-module.c:991`, `:792`
```c
    return spa_loop_add_source(loop, &impl->qdb_watch_source);

    free(impl);
```
The source is embedded in `impl` and registered on the main loop. `impl_decref` (`:764-793`) never removes it or calls `qdb_close`. After module unload, or an init failure past `:1811` (e.g. `connect_stream` failing at `:1821-1822`), the loop still polls the descriptor and calls `qdb_cb` through freed memory on the next QubesDB event. **Coverage:** none. **Fix/test:** in `impl_decref`, remove the source and close the handle when `impl->qdb` is set. ASan harness with stub libvchan (init returns NULL) and stub qdb: load fails cleanly and a later loop iteration touches nothing.

## 6. PipeWire: configured AudioVM XID is dropped; parse errors become domain 0 — MEDIUM | logic error
`pipewire/qubes-pw-module.c:1800`, `:1803`, `:371-373`
```c
        int domid_from_props = get_domid_from_props(props);

        if (domid_from_props<0) {

    if (parse_number(peer_domain_prop, INT_MAX / 2, &domid, "domain ID")) {
        pw_log_debug("Cannot parse domid");
        return -errno;
```
A valid property skips the branch and is never stored, so `impl->domid` keeps its `calloc` value 0 and both vchans are offered to dom0 despite the documented `org.qubes-os.audio-domain-xid`. On failure callers return `-errno`, but `parse_number` zeroes `errno` (`:177`) and leaves it unset for trailing junk or out-of-range, giving 0, a valid domain (also `:384-386`). An empty string parses as 0. The failure is toward dom0: misrouting, not disclosure. **Coverage:** none. **Fix/test:** assign `impl->domid` in an `else`; return `parse_number`'s code; reject empty input. Unit-test `"7"`, `"7x"`, `""`, `"99999999999"` → 7, `-EINVAL`, `-EINVAL`, `-ERANGE`.

## 7. PulseAudio: control commands use a blocking send on the I/O thread — MEDIUM | unbounded blocking
`pulse/module-vchan-sink.c:168-171` (also `:199`, `:234`, `:274`)
```c
    if (cmd != 0) {
        if (libvchan_send(u->rec_ctrl, (char*)&cmd, sizeof(cmd)) < 0) {
            pa_log("vchan: failed to send sink cork cmd");
        }
```
No space check precedes the send. The command ring is requested at 128 bytes (`:525`) and only the peer drains it. With the audio daemon absent or stalled, commands fill the ring and the next send waits inside the I/O thread that PulseAudio state changes block on. The PipeWire module guards the same write (`pipewire/qubes-pw-module.c:1061-1064`). Blocking is libvchan's contract; the library is not on this host. **Coverage:** none. **Fix/test:** send only when `libvchan_buffer_space() >= sizeof cmd`, else remember the wanted state and send from `thread_func` once space returns. Stub-libvchan unit test with an 8-byte ring: three state changes never block.

## 8. Clipboard-wipe timer trusts requestor-supplied and stale X timestamps — MEDIUM | logic error in privacy control
`gui-agent/vmside.c:1500`, `:1502-1503`
```c
    g->time = req->time;

    if (g->clipboard_wipe &&
            g->time > g->clipboard_last_access + CLIPBOARD_WIPE_TIME) {
```
`req->time` is chosen by the requesting client. With `CurrentTime` (0) the 60 s test is false and old data is served; `:1579` then stores 0 as last access, so the next honest request wipes early. `:2643` stamps arrival with the time of the last X event seen, possibly minutes old, so a first paste can be wiped at once. **Coverage:** none. **Fix/test:** keep last access and the comparison on `CLOCK_MONOTONIC`. Unit-test a pure `clipboard_expired(now, last)` at 59999 and 60001 ms; Xvfb regression with an injected clock: a `CurrentTime` request after 61 s gets an empty string.

## 9. Smaller confirmed defects — LOW each; coverage: none

| Location and verbatim line | Class and cause | Fix and test |
|---|---|---|
| a. `xf86-input-mfndev/src/qubes.c:629` `xf86_qubes_pixmap_add_to_list(priv);` | Resource leak: queued for ACK before the size check at `:636-646`. Oversized windows reply length 0, which the agent drops (`gui-agent/vmside.c:688-692`), so no ACK pops the entry and each failure pins a pixmap's grant pages. | Queue just before `:651`. Unit test with stub pixmap: oversized input leaves refcount and list unchanged. |
| b. `pipewire/qubes-pw-module.c:1293` `size = bd->chunk->size;` | Missing bound: never clamped to `bd->maxsize` before `libvchan_send` (`:1311`); `:1291` aborts on a non-zero offset; the return at `:1297` never requeues `buf`; the `timerfd` from `:587` is never stored or closed. | Clamp, requeue on every exit, delete `:587-592`. Unit-test the clamp; count descriptors across load/unload. |
| c. `gui-agent/encoding.c:90` `case 0xF4:` | Logic: `total_size` is never set, so `:106` returns 0 and valid U+100000..10FFFF is rejected. | Add `total_size = 4;`. Table-driven unit test incl. `F4 80 80 80`. |
| d. `gui-agent/vmside.c:508` `return CURSOR_DEFAULT;` | Leak: oversized cursor image never `XFree`d. Also unfreed: `XGetAtomName` at `:1572`, first property buffer at `:1306`; `:1713` orphans the old embedder window on a repeated dock request. | Free each; ignore dock when `is_docked`. LeakSanitizer loop under Xvfb. |
| e. `vmside.c:1634` `if (ret && act_type == g->xembed_info && nitems == 2) {` | Logic: `Success` is 0, so the body is dead; `:1628` returns for docked windows, opposite to its comment. | `ret == Success && act_fmt == 32`, `!wd->is_docked`. Xvfb: toggling `XEMBED_MAPPED` maps/unmaps. |
| f. `vmside.c:2084` `#define SUPPORTED_ATOMS 6` | Off-by-one: seven names follow (`:2116-2123`); slot 6 is overwritten at `:2126`, so `_NET_WM_STATE_HIDDEN` is not advertised (`:2142`). | Count with `QUBES_ARRAY_SIZE`. Xvfb: `_NET_SUPPORTED` has 7 atoms. |
| g. `vmside.c:1337` `g->incr_active = true;` | State: cleared only on completion or failure; after an abandoned INCR image, later replies are eaten as chunks (`:1591`) and copy-out stalls. | Reset in `handle_clipboard_req` (`:2609`). Xvfb: abandoned INCR, then text copy works. |
| h. `window-icon-updater/icon-sender:248` `size = (icon_data[index], icon_data[index + 1])` | Unhandled input: IndexError on odd-length data; `:222` uses unset `pixel`; `:373` `log.exception()` lacks its message. Only `NoIconError` is caught (`:277`), so one malformed window stops the sender. | Validate lengths, catch per-window errors. pytest with fake xcffib replies. |
| i. `pulse/module-vchan-sink.c:781` `data_sink.card = u->card;` | Copy-paste in the SOURCE block: the source gets no card. | `data_source.card`. Integration: source lists its card. |
| j. `appvm-scripts/usrbin/qubes-set-monitor-layout:28` `xrandr --addmode $output_name $mode_name` | Shell quoting: stdin fields unquoted and unvalidated (also `:25`, `:43`). Callers are trusted, so hardening. | Require `^[0-9]+$`, quote, use an argv array. Shell test with stub `xrandr`. |

Nothing reportable in `clipboard-png.c`, `list.c`, `unix-addr.h`, `qubes-gui-runuser.c`.
