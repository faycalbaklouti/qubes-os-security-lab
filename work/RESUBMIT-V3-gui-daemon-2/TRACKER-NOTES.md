# Tracker notes from RESUBMIT-V3-gui-daemon-2 (16 Dec 2026)

Problems seen while reworking our qubes-gui-daemon PRs and kept out of them (C3.8 (c)). None is a security issue; all are on `main` 4d8c2519. Non-security submissions are stopped (user, 14 Dec), so these stay here. Source reading only unless a line says otherwise.

## pacat-simple-vchan (seen with #200)

1. During a reconnect to dom0's audio server (`pulseaudio_reconnect()`), `u->play_stream` and `u->rec_stream` are NULL while the record vchan's handler stays registered. With the microphone attached, `send_rec_data()` and the START/STOP commands can reach libpulse with a NULL record stream. Owner: the record state machine, which our #198 also changes. Not reproduced.
2. After a reconnect the READY handler registers a second record-vchan watch without freeing the first. Not reproduced.
3. A qube can still make its own daemon handle and log every command of a flood (one log line per UNCORK). With #200 memory stays flat (proof page), but the CPU and log volume remain.
4. `stream_drain_complete()` drops the operation returned by `pa_context_drain()` without releasing it: one per end of the playback vchan.
5. After the playback stream is freed, a CORK command logs "Stream already corked" (the request is stored as corked). Two councils called the line imprecise; changing it would change the tested build, so #200 keeps it.

## qubes-guid (seen with #191 and #196)

6. `parse_cmdline_prop()`: an empty item in `-p NAME=c:1,,2` ends qubes-guid through `assert(i == nelements)` (shown on `main` and with #191 on 16 Dec, perf host). Only a dom0 user can pass this option. A fix needs a decision on what an empty item means (skip or reject).
7. `update_work_area()` at start-up: a too-short `_NET_WORKAREA` still ends qubes-guid, because no previous work area exists yet (`Work area 0x0 smaller than 2 * border width`); #196 covers a running qubes-guid only. Source reading.
