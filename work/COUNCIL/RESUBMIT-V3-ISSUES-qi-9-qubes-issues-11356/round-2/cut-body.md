### Qubes OS release

R4.3.2, qubes-gui-daemon-4.3.20-1.fc41 in dom0.

### Brief summary

A qube's GUI daemon (qubes-guid in dom0) exits and all its windows disappear. This happens when the dom0 root window's `_NET_CURRENT_DESKTOP` points past the end of its `_NET_WORKAREA`. Every running qube's qubes-guid reads these properties when they change, so probably all qubes lose their windows at once. Only the test qube's daemon saw the bad values; the others were paused.

### Steps to reproduce

Run these commands in dom0 on a test system only. Every running qube can lose its windows.

1. `qvm-run test-qube xterm`
2. `xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP` (save both values)
3. `xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768`
4. `xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2`
5. Restore both values from step 2 with the same `xprop -set` commands (no spaces between numbers).

### Expected behavior

The xterm stays open.

### Actual behavior

qubes-guid logs `ErrorHandler: BadValue` for `X_GetProperty` and exits with status 1. The xterm disappears.

### Additional information

- Cause: qubes-guid reads `_NET_WORKAREA` from offset `current_desktop * 4`, which is past its end. The X server answers BadValue and the error handler exits: https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L508-L511
- `update_work_area()` already handles a work area that is too short. It logs "Invalid _NET_WORKAREA property (window manager bug?)" and keeps the old values, but this case never reaches that path: https://github.com/QubesOS/qubes-gui-daemon/blob/0542143e1bafbab52230feb8bed8433d86672ff2/gui-daemon/xside.c#L526-L536
- Fix: QubesOS/qubes-gui-daemon#196 (open). It reads the property from its start, so a short work area reaches the existing "window manager bug?" path. In the same run, the PR build logged that message and kept the window.
- Workaround: none tested.
- Limitation: I set the properties directly with xprop. I know of no window manager that produces this state.
- Proof (dom0 display of Qubes OS 4.3.2 on hardware, xfwm4 4.18, with full-screen captures before and after): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-issues__11356/README.md

<details><summary>qubes-guid 4.3.20 stderr after steps 3 and 4</summary>

```
ErrorHandler: BadValue (integer parameter out of range for operation)
                 Major opcode: 20 (X_GetProperty)
                 Minor opcode: 0
                 Value:        0x8
                 Failed serial number:  1018
                 Current serial number: 1018
qubes-guid exit status: 1
```

</details>

Written with AI assistance: AI models found the bug, ran the steps on the dom0 screen of Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.
