# Tracker notes: QubesOS/qubes-gui-daemon defects found while revising #199, #200 and #201

None of these has a security impact under the Qubes threat model, and no user has reported them. Under the stop on non-security submissions (14 Dec) they stay here as notes, with no PR or issue. Each was found by reading `main` 4d8c2519 while revising the PRs below; the ones marked "seen" also showed up in a test.

## 1. shmoverride: the cleanup path closes the libxenctrl handle only when it is NULL

`shmoverride/shmoverride.c`, `try_init()`, label `cleanup:`: `if (!xc_hnd) { xc_interface_close(xc_hnd); xc_hnd = NULL; }`. The condition is inverted. When `xc_interface_open()` succeeded and a later step fails (no display number, `shm.id` locked by another X server, `ftruncate`, `fchmod`, `mmap`), the open handle stays open. `xc_interface_close(NULL)` returns 0 (Xen 4.19 `tools/libs/ctrl/xc_private.c`), so today's call is harmless but does nothing.

- Impact: one leaked privcmd handle per X server that runs without the override. No visible effect.
- Seen: the stub test that #199's first version shipped (`test-shmoverride.c`, case `locked`) fails on `main` and on the #199 revision (`xc_close_calls == 1`) and passes with the flipped condition (the old PR head).
- Fix: `if (xc_hnd)`. One line, in its own commit or PR.

## 2. pacat-simple-vchan: the vchan watches stay active while it reconnects to the audio server

`pulse/pacat-simple-vchan.c`, `pulseaudio_reconnect()`: on `PA_ERR_CONNECTIONTERMINATED` it frees `play_stream` and `rec_stream` and creates a new context. The playback and record vchan watches (`play_stdio_event`, `rec_stdio_event`) stay registered until the new context is ready. Until then:

- playback data from the qube: `vchan_play_callback()` passes the NULL `u->play_stream` to `pa_stream_writable_size()`, which asserts;
- CORK and UNCORK: covered by #200's first commit;
- START and STOP with the microphone allowed: `pa_stream_cork(u->rec_stream, ...)` with a NULL stream asserts. At the end of each record-vchan event, `send_rec_data()` asserts on the NULL stream too.

So restarting dom0's audio server (`systemctl --user restart pipewire-pulse`) while a qube plays audio can make that qube's `pacat-simple-vchan` abort. This is read from the code, not run. Owner of the state: `pulseaudio_reconnect()`. Stop watching both vchans until the context is ready again, instead of more NULL checks.

## 3. pacat-simple-vchan: a second record-vchan watch after a reconnect

`context_state_callback()`, `PA_CONTEXT_READY`: `u->rec_stdio_event = io_new(...)` without freeing an earlier watch. After `pulseaudio_reconnect()` the old watch is still registered (note 2), so the same fd gets two callbacks and one `io_event` leaks per reconnect. Read from the code. The fix belongs with note 2.

## 4. pacat-simple-vchan: the `pa_context_drain()` operation is never released

`stream_drain_complete()`: `if (!pa_context_drain(u->context, context_drain_complete, NULL))` drops the returned `pa_operation` without `pa_operation_unref()`. One operation leaks per end of the playback vchan. The process starts over (`goto main`) after each one, so the leak grows with each reconnect of the qube's audio agent. It is slow, because each reconnect needs the qube to close and reopen its vchans. Fix: keep the pointer, unref it when it isn't NULL. The same idiom as #200's second commit, left out of that commit because it isn't what the PR shows.

## 5. pacat-simple-vchan: a command flood costs CPU time and one log line per command

Every CORK, UNCORK, START and STOP is handled and logged on its own. A qube that sends commands in a loop keeps its own audio daemon busy and fills its log (500,000 UNCORK: 500,000 "Stream uncork" lines, 49 s on `main` in the run of 12 Dec). It only slows down that qube's own audio. #200 first tried to merge each batch of commands. That changed how mixed commands take effect, so the revision dropped it. Leave as is unless a maintainer asks.
