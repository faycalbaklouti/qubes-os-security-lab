Title: xside: read _NET_WORKAREA from its start [bug:low]

qubes-guid exits, and all windows of the qube disappear, when `_NET_CURRENT_DESKTOP` points past the end of `_NET_WORKAREA`. The cause is that `update_work_area()` starts reading `_NET_WORKAREA` at the current desktop's entry. If that offset is past the end of the property, the X server answers BadValue, and `x11_error_handler()` treats that as fatal. I don't know of a window manager that produces this state. xfwm4 4.18 doesn't when it switches from 4 workspaces to 1, so I produced it by setting the properties by hand.

Fix this by reading the property from offset 0 up to the current desktop's entry, and then using that entry. If the property is too short, the existing "Invalid _NET_WORKAREA property" path keeps the previous work area.

I didn't ignore BadValue in `x11_error_handler()` instead. That handler is global and would hide real errors from other requests, and the failed read would still make qubes-guid exit.

At start-up qubes-guid has no previous work area yet. So I think a property that is too short still ends it there.

Fixes QubesOS/qubes-issues#11356

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware. I built dom0 packages of `main` (4d8c2519) and of this commit, and ran qubes-guid for a test qube on a nested X server (Xephyr) with no window manager. Then I pointed the current desktop past the end of `_NET_WORKAREA`. With `main`, qubes-guid exited with BadValue from X_GetProperty and the qube's window disappeared. With this change it kept running and logged "Using old values" with desktop 2's work area, and the window stayed. On the normal xfwm4 session with 4 workspaces, switching workspaces kept qubes-guid running, and a maximized qube window still stopped at the panel. I didn't test with a window manager that produces this state, because I don't know of one. Proof: [run 1](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__196/README.md), [run 2](PROOF_URL).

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
