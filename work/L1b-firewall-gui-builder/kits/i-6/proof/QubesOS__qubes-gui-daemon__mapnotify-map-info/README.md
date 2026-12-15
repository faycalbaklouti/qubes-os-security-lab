# qubes-gui-daemon: MSG_MAP sent on MapNotify carries 4 uninitialized bytes

End-to-end record for the fix on branch `i6-mapinfo-init` of `QubesOS/qubes-gui-daemon`
(base `main` 4d8c2519ec7037d4cf7199404505418d343e401d; one line: `struct msg_map_info map_info = { 0 };` in
`process_xevent_mapnotify()`).

## Result (bare-metal Qubes OS 4.3, real Xen, real X display, 12 Dec 2026)

A throwaway qube showed a tray icon 5 times per run. Each time dom0 docked and mapped the icon's window and
`qubes-guid` sent the qube `MSG_MAP`. The qube's GUI agent logged every byte it received from dom0
(`vchanlog.so`, LD_PRELOAD on `libvchan_read`), and `parse_msg_map.py` decoded the messages.

| `qubes-guid` binary | `MSG_MAP` received | `transient_for` values received |
|---|---|---|
| installed package `qubes-gui-daemon-4.3.20-1.fc41` (run 1) | 5 | 0 x5 |
| built from upstream `main` 4d8c251 (project Makefile) | 5 | **`0xbcb79b5a` x5** |
| built from the fix branch (same build) | 5 | 0 x5 |
| installed package (run 2) | 5 | 0 x5 |
| fix branch (run 2) | 5 | 0 x5 |

In an earlier single-icon run the `main` build sent `0x29b68b5a`. The low 12 bits (`0xb5a`) are the same
in both values and the rest changes between runs, which looks like the low half of an address (a guess, not
verified).

The installed Fedora package sent 0 in all 10 maps. Its machine code has the same bug, though:
`stock-4.3.20-fc41-mapnotify-disasm.txt` shows the 8-byte buffer at `-0x1e8(%rbp)` passed to the write with
only `-0x1e4(%rbp)` (`override_redirect`) stored. The stack slot simply held 0 in these runs.

Regression check, in every run: the tray icon was docked (`MSG_MAP` received) and a normal application window
(`xfce4-terminal`) opened and was found in dom0 by title (`xdotool search`).

## Environment

- Host: bare-metal Qubes OS 4.3.2, `qubes-gui-daemon-4.3.20-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`,
  `xen-runtime-4.19.6-7.fc41`, `xfce4-panel-4.18.6-2.fc41`, dom0 kernel `6.18.66-2.qubes.fc41`, KSM off,
  screen saver and DPMS off before and after (`xset q` in the log).
- Qube: throwaway AppVM on `fedora-44-xfce`, `qubes-gui-agent-4.3.21-1.fc44`.
- Test binaries: built in a `fedora:41` container with gcc 14.3.1 and the project Makefile (`-O2 -Wall -Wextra
  -Werror`), Qubes headers from qubes-gui-common f8237f66 (`build_guid_fc41.sh`, `build-guid-fc41.log`). They were
  run from `/tmp` with the exact arguments `qvm-start-daemon` gave the stock daemon; nothing in dom0 was replaced.
- This host's `qvm-start-daemon` skips every qube because `app.local_name` resolves to the host name, so
  `start_gui.py` calls the same `start_gui()` code with `local_name` set to `dom0`.

## Files

- `e2e-gui.sh`, `e2e-gui.log`: the dom0 script and its full output.
- `vchanlog.c`, `parse_msg_map.py`, `tray.py`, `start_gui.py`, `shot.py`: the helpers.
- `rx-*.bin`: the raw bytes each run delivered to the qube's GUI agent.
- `xside-o2-pre-fix.log`, `xside-o2-post-fix.log`: gcc 13 `-O2` code for the same lines before and after
  (the fix adds `movl $0x0,0x28(%rsp)`).

## Not covered

- What those 4 bytes contain in general, and whether they can be used for anything; only the observed values
  are reported.
- An RPM built from the branch was not installed in dom0; the binaries were started by hand next to the stock one.
- No screenshots: the change has no visible effect. The screen captures taken during the run are not published
  because they show an unrelated dialog from another test on the same host.
