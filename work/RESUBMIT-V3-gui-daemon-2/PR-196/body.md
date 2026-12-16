If `_NET_CURRENT_DESKTOP` points past `_NET_WORKAREA`, qubes-guid exits and all the qube's windows disappear. `update_work_area()` starts reading at the current desktop's entry. For an offset past the end, the X server returns BadValue, which `x11_error_handler()` treats as fatal. I don't know of a window manager that produces this state.

Read from offset 0 through the current desktop's entry and use that entry. If the property is too short, the existing "Invalid _NET_WORKAREA property" path keeps the previous work area.

Ignoring BadValue in the global `x11_error_handler()` would hide errors from other requests. The failed read would still make qubes-guid exit.

At startup, qubes-guid has no previous work area, so I think it still exits if the property is too short.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware. I built dom0 packages of `main` (4d8c2519) and of this commit, and ran qubes-guid for a test qube on a nested X server (Xephyr) with no window manager. I set the properties by hand to point past `_NET_WORKAREA`. With `main`, qubes-guid exited with BadValue from X_GetProperty and the qube's window disappeared. With this change it kept running and logged "Using old values" with desktop 2's work area, and the window stayed. On the normal xfwm4 session with 4 workspaces, switching workspaces kept qubes-guid running, and a maximized qube window still stopped at the panel. xfwm4 4.18 didn't trigger this when I reduced the workspace count from 4 to 1. Proof: [run 1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__196/README.md), [run 2](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__196-revision/README.md).

</details>

<details><summary>Decisive lines</summary>

This change, after `_NET_WORKAREA` is cut to one entry with the current desktop at 2:

```
   qubes-guid alive: yes, qube windows on :17: 1
   Invalid _NET_WORKAREA property (window manager bug?):
      nitems 4 (expected 12)
   Using old values:
         x: 0
         y: 40
     width: 700
    height: 500
```

`main`, same step:

```
   qubes-guid alive: no, qube windows on :17: 0
   ErrorHandler: BadValue (integer parameter out of range for operation)
                    Major opcode: 20 (X_GetProperty)
```

</details>

Fixes QubesOS/qubes-issues#11356

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
