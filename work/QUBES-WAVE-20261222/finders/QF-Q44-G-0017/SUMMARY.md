# Audit Summary: Q44-G-0017

- **Chunk:** `Q44-G-0017` (`r44`, class `G`)
- **File & range:** `qubes-gui-daemon/pulse/pacat-simple-vchan.c:1-890` (`r43` identical)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 26
- **clean:** 16
- **lead:** 10 (`pulseaudio_reconnect`, `stream_drain_complete`, `start_drain`, `process_playback_data`, `playback_stream_drain_cb`, `send_rec_data`, `vchan_play_callback`, `vchan_rec_callback`, `stream_state_callback`, `context_state_callback`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 5 leads)

### High (5)
- `Q44-G-0017-01` (`pacat-simple-vchan.c:398`): Blocking `libvchan_write`/`libvchan_read` (plus ring TOCTOU under `-n`) and `pa_glib_mainloop` priority let a qube block microphone detach and continue capturing audio (`guest -> dom0/AudioVM`). Duplicate of `ADV:05-HIGH` / `QubesOS/qubes-issues#11368` / open unmerged PR `QubesOS/qubes-gui-daemon#198`.
- `Q44-G-0017-02` (`pacat-simple-vchan.c:454`): Unbounded `while (libvchan_data_ready(u->rec_ctrl) >= 4)` loop in `vchan_rec_callback` starves `control_socket_callback` (bypassing PR #198's non-blocking vchan fix) and amplifies 4-byte guest commands into unconditional dom0 `qdb_write` + `qubesd` watch wakeups (`mic.py:250-276`) and unthrottled stderr logs (`guest -> dom0/AudioVM`). **New** (not covered by PR #198, PR #200, or `11330c`).
- `Q44-G-0017-03` (`pacat-simple-vchan.c:509`): Discarded `pa_operation *` on `pa_stream_cork` (`337, 469, 482, 509, 573, 579`) and `pa_context_drain` (`181`) allows unprivileged guest `UNCORK` floods to leak dom0/AudioVM RAM without bound. Duplicate of `ADV:31-MEDIUM` (`11330c`) / open unmerged PR `QubesOS/qubes-gui-daemon#200`.
- `Q44-G-0017-04` (`pacat-simple-vchan.c:487`): Unchecked `NULL` streams (`469, 482, 487, 509, 366, 435`) and overlapping/repeated `start_drain` assertions (`167, 295`) let a guest trigger `SIGABRT` crashes in dom0/AudioVM. Post-drain `CORK`/`UNCORK` covered in open PR `QubesOS/qubes-gui-daemon#200`; overlapping drain and PulseAudio reconnect `NULL`-stream paths covered only in `ADV:31-MEDIUM` (`11330c`), not in PR #200.
- `Q44-G-0017-05` (`pacat-simple-vchan.c:531`): `stream_state_callback` frees `u->play_stdio_event` without setting it to `NULL` (dangling across `quit: -> goto main;`, heap UAF/double-free), and `pulseaudio_reconnect` leaks/duplicates `play_stdio_event` and `rec_stdio_event` without clearing stale flags or callbacks. Covered in `ADV:31-MEDIUM` (`11330c`), not yet submitted upstream.

### Medium (0)
- None.

### Low (0)
- None.

## Ledger Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0017 LEDGER.tsv` -> `OK Q44-G-0017 rows=26` (exit 0).
