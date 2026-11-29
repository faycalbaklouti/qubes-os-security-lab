# QSB-01: Cross-qube global clipboard injection, unbounded VM-driven dom0 memory leak, and GUI/icon daemon DoS in qubes-gui-daemon

- **Threat-Model Classification:** **IN QUBES OFFICIAL QSB THREAT MODEL** (Untrusted qube -> dom0 `qubes-guid` / cross-qube global clipboard integrity & dom0 resource exhaustion)
- **Date:** 2026-11-29
- **Component:** `QubesOS/qubes-gui-daemon` (commit `9d1dc96`, version `4.4.0`, upstream `main`)
- **Severity:** **MEDIUM** (cross-qube clipboard injection + dom0 memory exhaustion + global GUI/icon service DoS)
- **Full Audit Report:** [audit/phase1/gui-daemon.md](../../audit/phase1/gui-daemon.md)

## Summary

Four VM-reachable defects were confirmed and reproduced in dom0 `qubes-gui-daemon`:

1. **Cross-qube global clipboard freshness bypass & stale injection (`gui-daemon/xside.c:1032, 1122, 1272, 1357-1410, 1483-1496, 1761`) — MEDIUM:**
   - `clipboard_requested` never expires and stays set across oversized, empty, and discarded replies.
   - Oversized and empty exits call `clear_clipboard()` *before* acquiring `inter_appviewer_lock()` and without checking timestamps, letting a stale reply wipe a newer clipboard copied from another qube.
   - The paste helpers stamp the cleared global clipboard with the pasting daemon's last *copy* timestamp rather than the current paste keypress time, moving the stored timestamp backwards. A compromised qube `A` that previously received a copy request and stayed silent can send a late reply *after* qube `B` copies and qube `C` pastes, silently populating the global clipboard so the user's next paste (with no new copy) delivers qube `A`'s data.
2. **Unbounded VM-driven dom0 memory leak (`gui-daemon/xside.c:1345, 1374-1380`) — MEDIUM:**
   After one user secure-copy on an untrusted qube, returning an empty `MSG_CLIPBOARD_DATA` leaves `clipboard_requested` set; every subsequent `MSG_CLIPBOARD_DATA` (up to 64 KB each) hits the timestamp-discard return at line 1380 without calling `free(untrusted_data)`. Reproduced: 100 messages permanently leak 6.4 MB inside dom0 `qubes-guid`.
3. **>10 MB clipboard image kills destination qube's dom0 GUI daemon (`gui-daemon/xside.c:1822` vs `gui-common/double-buffer.c:34, 54`) — MEDIUM:**
   `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` permits 32–64 MB images, but `write_data()` routes through `double-buffer.c` capped at `BUFFER_SIZE_MAX = 10000000`, calling `exit(1)` on the destination qube's dom0 `qubes-guid` while holding the inter-daemon lock.
4. **Any untrusted qube can terminate dom0's global `icon-receiver` service (`window-icon-updater/icon-receiver:308, 331, 434-436`) — MEDIUM:**
   `ICON_MAXSIZE = 2048` allows a `2048x2048` RGBA icon whose X11 `ChangeProperty` request length (`4194312` units) exceeds Xorg's `4194303` maximum. `libxcb` closes the X connection permanently and `main()` calls `sys.exit(1)`, breaking window icon updates for all qubes until restart.
5. **Additional dom0 hardening defects (`F5–F8`, LOW):** metadata parser rejects legal qube names containing `.` and leaks 2 FDs per failure (`xside.c:920`); `-p NAME=c:...` allocates `nelements * 4` instead of `sizeof(long)` (`xside.c:4594`); `pacat-simple-vchan.c` NULL deref & double-free on PulseAudio reconnect; window off-screen/transient logic slips (`xside.c:2108, 2802, 3231`).

## Real-Life Impact

- **Cross-qube clipboard integrity violation:** In real workflows where users copy from an untrusted qube once, then later copy/paste between trusted qubes (e.g., `vault` -> `work`), the untrusted qube can inject unexpected content into a subsequent paste or silently wipe another qube's clipboard.
- **dom0 availability / OOM DoS:** An untrusted qube can exhaust dom0 RAM via unbounded leaked clipboard buffers in `qubes-guid`, crash another qube's GUI daemon when an oversized screenshot/image is pasted, or terminate dom0's `icon-receiver` globally.

## Patching & Verification

- Defensive patch & ASan/UBSan + pytest regression suite currently running in Wave-3 (`patches/qubes-gui-daemon.patch`).
