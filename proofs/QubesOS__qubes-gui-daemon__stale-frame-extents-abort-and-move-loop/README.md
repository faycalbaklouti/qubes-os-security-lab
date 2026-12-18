# GUI daemon: stale frame extents on a remapped popup abort the qube's `qubes-guid` or make it loop

A qube can make its own GUI daemon in dom0 abort, or spend seconds in a loop of window moves, with a sequence of ordinary GUI messages. It maps a normal window, which `xfwm4` frames and marks with `_NET_FRAME_EXTENTS`, unmaps it (the window manager removes the frame but leaves the property), and maps the same window again as a popup (`override_redirect=1`). The daemon still subtracts the stale extents when it places the window. A configure message that puts the popup at the far corner of the allowed range then drives the daemon's coordinates past the limits that `do_shm_update()` asserts, and the next image update aborts the process. A configure near the top edge of the screen instead makes the daemon and the X server bounce the window between `force_on_screen()` and the move: 116 to 125 moves per message on the real `xfwm4`, and over 61 seconds per input in the fuzzer's window-manager model.

This is the same stale-property bug that [advisory 23](../../advisories/02-outside-threat-model-worth-fixing/23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic.md) describes as a popup overlapping the dom0 panel. The advisory's patch also fixes the abort and the loop. Only the sending qube's own `qubes-guid` is affected: that qube's windows disappear until a GUI daemon for it is started again, and no other qube or dom0 state is touched. So this is a denial of service that stays inside one qube's GUI session: `bug:low`, tracker only ([audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md)).

| | |
|---|---|
| Component | `qubes-gui-daemon`, `gui-daemon/xside.c`: `moveresize_vm_window()`, `process_xevent_configure()`, `force_on_screen()`, `do_shm_update()` |
| Versions | `main` at `4d8c2519ec70` and the shipped `qubes-gui-daemon-4.3.20-1.fc41` (`/usr/bin/qubes-guid` SHA-256 `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04`, built with assertions) |
| Configuration | default: dom0 as the GUI domain with `xfwm4`; popups allowed (the `gui-override-redirect` feature not disabled) |
| Found by | the [13 December GUI fuzzing](../QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/README.md): 7 abort artifacts and 15 timeout artifacts from the workers with the window-manager model |

## Why it happens

The shipped binary and `main` assert in `do_shm_update()` that the window's coordinates lie within `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` and `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]` (16384 and 6144). `handle_configure_from_vm()` clamps what the qube asks for to that range. But `moveresize_vm_window()` then reads `_NET_FRAME_EXTENTS` from the window and subtracts the left and top extents, 5 and 29 pixels under `xfwm4` 4.18, before calling `XMoveResizeWindow()`. For an unframed popup the X server reports the moved position back, `process_xevent_configure()` copies it into the window's coordinates, and they are now past the limit. The next `MSG_SHMIMAGE` or expose event aborts. Near the top edge, `force_on_screen()` clamps the y coordinate back into the work area and moves the window again, which subtracts the extents again, and so on until the window has left the screen.

## Fix

Advisory 23's patch reads `_NET_FRAME_EXTENTS` only for framed, non-popup windows. The lane also wrote its own patch ([`patch/`](patch/), one each for `main` and 4.3.20), which adds the same guard and further checks the property's type and format, always frees the property buffer, and deletes a stale property when it moves a popup. Drop the `Co-authored-by` trailer added by the export tool.

## Results

All runs used daemons built with Clang and `-fsanitize=address,undefined` against `Xvfb` with the shipped 4.3.20 `shmoverride.so`, in a Fedora 41 container. The replays of the campaign artifacts used the harness's window-manager model; the hand-made cases ran against the real `xfwm4-4.18.0-4.fc41`. Whether KSM was on at the host wasn't recorded, and no result depends on timing or memory beyond the loop counts.

Advisory 23's patch, on the campaign artifacts ([`../QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/evidence/triage.tsv`](../QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/evidence/triage.tsv)):

| Artifacts | stock `main` and 4.3.20, WM model | with the advisory 23 patch, WM model |
|---|---|---|
| 7 abort inputs | exit 77, assertion in `do_shm_update()`, on 7 of 7 for both versions | exit 0 on 7 of 7, 12 to 40 ms each |
| 15 timeout and slow inputs | 8.5 s to over 61 s per input; 3 on `main` and 2 on 4.3.20 hit libFuzzer's 61 s timeout | exit 0 on 15 of 15, 11 to 42 ms each |

The same abort against the real `xfwm4`, with two hand-made inputs ([`real-xfwm4-before-after.log`](real-xfwm4-before-after.log)): exit 77 on stock `main` and on stock 4.3.20, exit 0 on both with the advisory 23 patch. Stock `main`:

```text
force_on_screen(from handle_configure_from_vm) returns 0: window 0x600188, xy -16384 -6144, wh 50 40, root window 1920 1080 borderwidth 0 is entirely off-screen
XMoveResizeWindow local 0x600188 remote 0x1, xy -16389 -6173 (vm_window is -16384 -6144) wh 50 40
process_xevent_configure(synth 0) local 0x600188 remote 0x1, 50/40, was 50/40, xy -16389/-6173 was -16384/-6144
U22-ASSERT: /work/build/src-main/gui-daemon/xside.c:2581: void do_shm_update(Ghandles *, struct windowdata *, int, int, int, int): Assertion `vm_window->x >= -MAX_WINDOW_WIDTH && vm_window->x <= MAX_WINDOW_WIDTH && "vm_window->x should have
exit=77
```

The lane's own patch, with [`poc/verify_f01.sh`](poc/verify_f01.sh) ([`poc/before-after.log`](poc/before-after.log); the three inputs as hex dumps in [`poc/`](poc/)):

| Case | stock | with the lane's patch |
|---|---|---|
| popup configured to (-16384, -6144), then an image update | exit 77, assertion, on `main` and 4.3.20 | exit 0 |
| popup configured to (-16384, 100), then an image update | exit 77 on both | exit 0 |
| popup configured to (1850, 10) near the top edge | 125 `XMoveResizeWindow` calls on `main`, 116 on 4.3.20 | 1 call |
| the 23 protocol seed inputs | n/a | all pass on both versions |

## Relation to other items

Advisory 23's finding H03-02 documented the panel overlap and held its patch as low impact. The abort and the loop weren't known then. The PR [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193), merged on 17 December 2026, stops a managed window from becoming a popup while it is still inside a frame, which removes the unbounded variant of the loop. Source review suggests a withdrawn window would keep `_NET_FRAME_EXTENTS`, leaving the abort and bounded loop. No build with that PR was tested.

## Limits

Nothing ran on a live dom0 display. The X server was `Xvfb` with the real `xfwm4`. The daemon ran as the fuzzing user. Only the audit tested the fixes. No second party has reviewed the lane's patch.

## Files

| Path | What |
|---|---|
| `patch/` | the lane's patch for `main` and for 4.3.20 |
| `poc/` | the verification script, its log, and the three inputs as hex dumps |
| `real-xfwm4-before-after.log` | the abort against the real `xfwm4`, stock and with the advisory 23 patch, both versions |

In the scripts, `/srv/audit/gui-fuzz` replaces the internal work path. Nothing else was changed.

Models used: fuzzing by Claude Fable 5.2, replay results and the real-`xfwm4` runs inspected by Gemini 4 Neon, patch files by Gemini 4 Carbon, verification by Gemini 4 Carbon, text by Claude Fable 5.1.

Written with AI assistance.
