# xside: keep override-redirect windows on one monitor [sec:low]

A malicious qube can put a frameless popup window across a monitor edge, so its colored border is partly off screen. It can also make one cover a whole monitor and still pass the 90% size limit. This needs a multi-monitor setup whose monitors differ in size or position.

Security grounds: a malicious qube controls the size and position of its override-redirect windows, and the colored border is the trust indicator that labels them in dom0. The precondition is a mixed-size multi-monitor layout. Shown on a dual-monitor Qubes OS 4.3.2 dom0: a 522x542 popup covered a whole 520x540 monitor.

The checks in `force_on_screen()` and `validate_override_redirect()` used the box around all monitors. They now use the RandR 1.5 monitor the window overlaps most (the closest one if none overlaps) for both the move back and the 90% limit. The monitor list is cached when the work area is refreshed, so a layout change updates it and a window message costs no X11 round trip. Without RandR 1.5 monitors, or with one monitor, nothing changes.

This narrows #4705 and does not close it. Two separate windows that are each under 90% of one monitor are still allowed.

<details><summary><strong>Testing and verification</strong></summary>

Run on Qubes OS 4.3.2 (`qubes-gui-dom0` 4.3.18, xfwm4 4.18.0) with `qubes-guid` built from this branch and mounted over the stock binary. The dom0 was a nested virtual machine with two RandR monitors of different size and offset, set with `xrandr --setmonitor`: 760x800 at +0+0 and 520x540 at +760+260. A red qube created three popups through the real GUI protocol. Both screenshots show the whole screen.

Before, a 522x542 popup kept `override_redirect` and covered the whole right monitor. After, it loses `override_redirect` and the window manager frames it. A 240x110 popup in the dead space above the right monitor moves from y=80 to y=260. A popup on the left monitor does not move. After a layout change (right monitor top moved from 260 to 340 and SIGHUP), a new popup lands at y=340.

![Before: the blue popup covers the whole right monitor with no window frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/before-multimonitor-or.png)

Before: the blue popup covers the whole right monitor. The green popup floats in dead space above it.

![After: the blue popup has a window frame and the green popup moved onto the right monitor](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229/after-multimonitor-or.png)

After: the blue popup is framed and the existing size-limit warning is shown. The green popup is on the right monitor.

Also checked: the build with `-Wall -Wextra -Werror` and with AddressSanitizer and UBSan (0 warnings in the changed code), the 9 existing Python tests, and a real-Xorg harness with the real `xside.c` over dual, stacked, triple and single layouts (26 of 26 scenarios, plain and with sanitizers). 1,252 cache refreshes under AddressSanitizer with leak detection leaked 0 bytes.

Not covered: two physical panels (the monitors were defined with `xrandr --setmonitor`) and windows that are already mapped when a monitor is unplugged. Those are not moved until their next configure or map message, as before.

Proof page with the full logs and the Xorg harness output: [https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ec021a4449d5c65425e187ada24d3793d631cb24/proofs/qubes-gui-daemon-multimonitor-or-20261229)

</details>

<details><summary>Before: stock qubes-guid</summary>

```
Monitors: 2
 0: MON-LEFT 760/200x800/200+0+0  Virtual-1
 1: MON-RIGHT 520/140x540/140+760+260
  [BEFORE] popup-large wid=81789324
    XWinAttr: x=758 y=258 w=522 h=542 bw=0 override_redirect=1
  [BEFORE] popup-above-monitor wid=81789325
    XWinAttr: x=850 y=80 w=240 h=110 bw=0 override_redirect=1
```

</details>

<details><summary>After: patched qubes-guid</summary>

```
  [AFTER] popup-large wid=81789325
    XWinAttr: x=4 y=24 w=522 h=542 bw=0 override_redirect=0
    _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
  [AFTER] popup-above-monitor wid=81789326
    XWinAttr: x=850 y=260 w=240 h=110 bw=0 override_redirect=1
  [AFTER] popup-normal wid=81789327
    XWinAttr: x=120 y=160 w=220 h=120 bw=0 override_redirect=1
```

</details>

<details><summary>Layout change and SIGHUP</summary>

```
 0: MON-LEFT 760/200x800/200+0+0  Virtual-1
 1: MON-RIGHT 520/140x460/120+760+340
  [HOTPLUG] popup-hotplug wid=81789334
    XWinAttr: x=850 y=340 w=240 h=110 bw=0 override_redirect=1
```

</details>

<details><summary>Xorg harness, patched</summary>

```
[dual-asym] popup in dead space above laptop  req=(2700,20 300x100) override_redirect=1 moved=1 final=(2700,180 300x100) monitor=[1920x1080+2560+180] frame_sides_visible=4/4 => ok
[hotplug] before reload(): popup (2700,150) -> y=180 (stale cache: old laptop top is 180) => ok
[hotplug] after reload(): cache matches server=1, popup (2700,150) -> y=400 (new laptop top is 400) => ok
SUMMARY layout=dual-asym scenarios=9 failing=0
```

</details>

Related to QubesOS/qubes-issues#4705

Written with AI assistance: Claude Sonnet 5.6 wrote the patch, Sonnet 5.5 this text, Opus 5.5 and Gemini 4 Carbon reviewed the change, and a real dom0 run produced the screenshots and logs.
