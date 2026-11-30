# GUI Daemon: Untrusted Qube Can Silently Replace Your Qubes Global Clipboard

- **Severity:** MEDIUM (Official Qubes Threat Model — untrusted qube -> global clipboard -> trusted qube)
- **Affected package:** `qubes-gui-daemon` (verified installed on live updated Qubes OS 4.3.2: `qubes-gui-dom0-4.3.18-1.fc41.x86_64`)
- **Adversarial verification:** Stale clipboard injection (`F1`) confirmed as QSB-grade by `anthropic/claude-fable-5-2`. *(Note: the dom0 memory leak `F2` is DoS-only; the >10 MB image paste bug `F3` affects `main`/R4.4 only, not Qubes 4.3.2.)*
- **Verbatim trace & replay:** [`.txt`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt) · [`.cast`](../../traces/03-gui-daemon-stale-clipboard-and-memory-leak.cast)
- **Verified patch:** [`patches/qubes-gui-daemon.patch`](../../patches/qubes-gui-daemon.patch) (36/36 ASan/UBSan/LSan + pytest pass)

## What Goes Wrong in Plain English
When you press `Ctrl+Shift+C` in a qube, `dom0` sets `clipboard_requested` and waits for that qube to send its clipboard contents. That request **never expires**, and pasting into another qube does not properly invalidate an earlier unfulfilled copy request from a different qube. A compromised qube you copied from once can hold back its reply and send attacker-controlled text much later, silently overwriting the global clipboard right before you press `Ctrl+Shift+V` into `vault` or a terminal.

Additionally, discarded clipboard replies return without calling `free(untrusted_data)`, letting a compromised qube leak unbounded heap memory in its `dom0` `qubes-guid` process (100 KB per 100 replies in our ASan/LSan test).

## How It Was Fixed & Verified
- Added a 30-second monotonic timeout on `clipboard_requested`, checked the clipboard timestamp under `inter_appviewer_lock` before clearing, handled 32-bit X11 timestamp wraparound safely, stamped paste operations so late replies after a paste are discarded, and freed `untrusted_data` on every exit path.
- Verified pre-fix (14/15 `test-xside` failures, 100 KB live leak) -> post-fix (15/15 `test-xside`, 4/4 `test-double-buffer`, 6/6 `test-pacat`, 11/11 pytest PASS with 0 bytes leaked under LeakSanitizer).
- Immediate operational guidance: [`advisories/WORKAROUNDS.md`](../WORKAROUNDS.md).
