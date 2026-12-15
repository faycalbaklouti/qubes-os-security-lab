# Tracker notes from the work on QubesOS/qubes-gui-daemon#193 and #198

Things seen on the way that are not part of either fix. None has a demonstrated security impact and nobody has reported them, so they stay in the tracker. Nothing here is queued. Each note says how far it was checked: run in the lab, or read in the source only.

Source read: qubes-gui-daemon `main` at `4d8c2519ec70`, xfwm4 4.18.0, libxenvchan from Xen 4.19, PulseAudio's `glib-mainloop.c`.

## From #193 (`gui-daemon/xside.c`)

### 1. A `MSG_UNMAP` right after `MSG_MAP` is lost

What breaks: the qube asks to unmap a window it has just mapped, and the window stays on screen.

How to see it: `handle_map()` calls `XMapWindow()`, which only sends a map request to the window manager. The `XUnmapWindow()` of the following `MSG_UNMAP` reaches the X server before the window manager has mapped the window, so it does nothing. The window manager then frames and maps the window, while qubes-guid has `is_mapped == 0`. Run in the lab: this is the first half of the race in the #193 proof (105 tries on `main`, the window ends framed and viewable in 90 of them).

Patch: none written. qubes-guid would have to unmap again when `MapNotify` arrives for a window with `is_mapped == 0`; `process_xevent_mapnotify()` does that only for a window that is not viewable.

### 2. `MSG_UNMAP` does not withdraw a minimized window

What breaks: nothing a user sees after #193. xfwm4 keeps the frame of a window the qube unmapped while it was minimized, because the window was already unmapped and no `UnmapNotify` is sent. ICCCM 4.1.4 asks a client to send a synthetic `UnmapNotify` to the root window in that case.

How to see it: the minimized case of the #193 proof, step "1-minimized, 2-unmapped": the window is unmapped and still framed, with `WM_STATE` 3.

Patch: none written. `XWithdrawWindow()` instead of `XUnmapWindow()` in the `MSG_UNMAP` handler would do it. It changes what the window manager sees for every unmap, so it needs its own test.

### 3. `_NET_FRAME_EXTENTS` stays on a window that xfwm4 released

What breaks: an override-redirect window that was managed earlier is placed 4 pixels left of and 24 pixels above the position the qube asked for (with the default xfwm4 theme).

How to see it: read in the source, not measured. `clientUnframe()` in xfwm4 deletes `_NET_WM_STATE`, `_NET_WM_DESKTOP` and `_NET_WM_ALLOWED_ACTIONS` and leaves `_NET_FRAME_EXTENTS`. `moveresize_vm_window()` subtracts that property from the position whenever it is set.

Patch: none written.

### 4. `restack_windows()` reads a pointer that `XQueryTree()` may not have set

What breaks: nothing in the shipped build. `children_list` is not initialized and the return value of `XQueryTree()` is not checked. `xside.h` defines `MAKE_X11_ERRORS_FATAL`, so a failed query ends the process before the pointer is read.

How to see it: read in the source.

Patch: none written; initializing the pointer is one word.

## From #198 (`pulse/pacat-simple-vchan.c`)

### 5. A qube that floods vchan events may keep the microphone setting from being read

What may break: the QubesDB watch that carries `qvm-device mic detach` is the oldest I/O event in pacat-simple-vchan's main loop. PulseAudio's glib main loop (`glib-mainloop.c`, `dispatch_func()`) runs one I/O event per iteration and takes the newest that is ready. The two vchan events and the PulseAudio socket are newer. A qube that keeps one of them ready on every iteration would keep the watch from running.

How far it was checked: read in the source, not run. A flood on a vchan also keeps the PulseAudio socket from being read, so no recorded audio flows during it; to get audio after a detach the qube would have to stop and start the flood in step with the arriving audio. No such run was tried. The #198 revision does not change this.

Patch: none written. Reading a pending watch at the start of `send_rec_data()` would close it for recorded audio in about 6 lines.

### 6. Attach and detach in quick succession can stop pacat-simple-vchan

What may break: `control_socket_callback()` stores the new setting and skips the stream change while `rec_stream_connect_in_progress` is set. When the stream then reports its state, `connect_disconnect_rec_stream_locked()` sees that the setting differs and starts the opposite change from inside the state callback: it hits `assert(!u->rec_stream)` when the stream has just become ready, or calls `pa_stream_disconnect()` on a stream pointer that was just set to NULL.

How far it was checked: read in the source, not run. It needs a detach within the few milliseconds a stream connect takes, by the user in dom0 and not by the qube.

Patch: none written. The PR head of #198 carried a repair for it, which the revision drops because the reported problem does not need it.

### 7. A hole in the record stream is never dropped

What may break: `send_rec_data()` returns when `pa_stream_peek()` gives no data. PulseAudio documents that a NULL pointer with a length above zero is a hole and must be dropped with `pa_stream_drop()`. If the server ever sent one, the stream would stay on it.

How far it was checked: read in the source, not run; no hole was seen in the lab runs.

Patch: none written.

### 8. The help text of `-b` no longer matches

What changes with #198: `-b` is described as "always block on vchan I/O". With the revision pacat-simple-vchan does not block on the record vchan; `-b` means that recorded audio waits for the qube instead of being discarded. The text was left alone to keep the fix to the bug.

### 9. pacat-simple-vchan exits when the qube's vchan server dies without closing

What breaks: the qube's audio stops until `pacat-simple-vchan` is started again.

How to see it: seen in the lab on `main` and on the revision alike. When the test program in the qube exited without calling `libvchan_close()`, pacat logged `vchan_is_eof`, started over (`goto main`) and then ended with `libvchan_client_init_async_finish: Invalid argument` (for example `logs/cases/pacat-rcmain-long.log` and `pacat-rc198-long.log` in the #198 proof folder). With a test program that closes its vchans pacat stayed up. Whether the qube's real PipeWire agent can leave the vchan in that state, for example when it is killed, was not tried.

Patch: none written.

### 10. After PipeWire restarts in dom0, recording stays paused

What breaks: an application that is recording in the qube gets no more microphone audio after the audio server in dom0 restarts, until it starts recording again.

How to see it: seen in the lab on `main` and on the revision alike (`logs/cases/pacat-rcmain-restart.log`, `pacat-rc198-restart.log` and the `g-*-restart-a.log` files in the #198 proof folder). After `systemctl --user restart pipewire pipewire-pulse wireplumber`, pacat logs "Reconnecting to PulseAudio server..." and creates both streams again, but there is no "Recording start" and the test program gets no more bytes. `context_state_callback()` sets `u->rec_requested = 0` each time the context becomes ready, and the recording stream starts corked. Not tried with the qube's real agent.

Patch: none written.

### 11. A vchan event during a reconnect to the audio server can stop pacat-simple-vchan

What may break: `pulseaudio_reconnect()` sets `u->rec_stream` to NULL and leaves `rec_allowed` as it is. Until the new recording stream exists, `vchan_rec_callback()` calls `send_rec_data(NULL, ...)`, which reaches `assert(s)` when the microphone is attached, and passes NULL to `pa_stream_cork()` when the qube sends a start or stop command.

How far it was checked: read in the source (a critic of the #198 council found it), not run. Present on `main`.

Patch: none written.

### 12. After a long stall the qube gets more old audio than before

What changes with #198: seen in the lab. After 35 s without reads the qube got 4,777,984 bytes with the revision and 608,256 bytes on `main`. `main` waits inside `libvchan_write()` and PipeWire drops what it can't deliver; the revision keeps reading and queues up to the stream's `maxlength` (4 MiB here, about 24 s). A reader that drains as fast as it can, like the PipeWire agent, catches up at once.
