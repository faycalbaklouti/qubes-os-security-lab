### Qubes OS release

R4.3 (qubes-gui-daemon 4.3.18-1 and 4.3.20-1, default Xfce with xfwm4 4.18; also seen with i3 4.25.1)

### Brief summary

A compromised qube controls its own GUI agent, and it can use that to cover the title bar and coloured frame that dom0 draws around its window. That decoration tells the user which qube a window belongs to, so a qube must not be able to draw over it. I tested on Qubes OS 4.3.2 with the default configuration, using a test client in place of the GUI agent. Its window was mapped as override-redirect inside the window manager's frame. The window then covered the title text and three sides of the frame. Only a thin band in the qube's colour stayed visible on top.

![Whole dom0 screen after the qube moved its window to 600x450 at 0,0; the green window covers the title bar](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/screenshots/main-min-4-configure-600x450.png)

qubes-guid refuses to change override-redirect only for a window it considers mapped ([xside.c](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L2277-L2281)). But a window the qube has unmapped can still sit in the window manager's frame. So the flag gets set, and qubes-guid then positions the window over its own frame.

### Steps to reproduce

You need a test client in place of the qube's GUI agent. The client and the dom0 scripts are in the [proof kit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/kit).

1. Map a normal 400x300 window and minimize it. The window manager keeps it framed.
2. Send `MSG_UNMAP`.
3. In one write, send `MSG_MAP` (override_redirect=0), `MSG_UNMAP`, `MSG_MAP` (override_redirect=1).
4. Send `MSG_CONFIGURE` for 600x450 at 0,0.

### Expected behavior

Either a managed window with its full frame and title, or an unframed override-redirect window with a border in the qube's colour.

### Actual behavior

The window is override-redirect inside the frame and covers the title text and three sides of the frame.

### Additional information

The fix is QubesOS/qubes-gui-daemon#193. Without it, the minimized case worked 5 of 5 times with xfwm4, on builds of main and, in an [earlier run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt), on the installed 4.3.18-1 and 4.3.20-1. A timing variant without minimizing worked 90 of 105 times, with both xfwm4 and i3. With the fix, it worked 0 times in each case.

Workaround: `qvm-features <qube> gui-override-redirect disabled`

I did not test KWin or other window managers, a GuiVM other than dom0, or a full attack that paints a fake title bar.

The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md) has the dom0 screenshots, logs and the kit.

Written with AI assistance: the AI found the bug, ran the tests on a bare-metal Qubes OS system, checked the screenshots and wrote this text. No person re-ran the steps by hand.
