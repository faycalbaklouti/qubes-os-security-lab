Issue: QubesOS/qubes-issues#11351, open, tag [sec:high]. Maintainers labelled it security and P: major. Bug report template. Our PR carries the fix and is open, with a maintainer review in progress: QubesOS/qubes-gui-daemon#193. So the issue stays short and points to it.

Title (new): A qube can cover the title bar and coloured frame of its own window [sec:high]

Qubes OS release: R4.3, qubes-gui-daemon 4.3.18-1 and 4.3.20-1, default Xfce (xfwm4 4.18); also seen with i3 4.25.1.

Security grounds (must open the Brief summary):
- Attacker: a compromised qube, which controls its own GUI agent (root in the qube is enough).
- Boundary: the window decoration that dom0 draws, the title bar with the qube's name and the frame in the qube's colour, which tells the user which qube a window belongs to. A qube must not draw over it.
- Precondition: default configuration; any qube with a GUI.
- Shown: on Qubes OS 4.3.2, a test client in place of the GUI agent got its window mapped as override-redirect inside the window manager's frame, and the window covered the title text and three sides of the frame. This is the covering itself; painting a fake title bar was not tested.

What the user sees: a qube window whose title bar text and coloured frame are hidden behind the qube's own pixels; only a thin band in the qube's colour stays visible on top.
Cause: qubes-guid refuses to change override-redirect only for a window it considers mapped. A window the qube unmapped can still sit in the window manager's frame, so the flag gets set and qubes-guid then positions the window over its own frame. Permalink: https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L2277-L2281

Steps to reproduce (needs a test client in place of the qube's GUI agent; the client and dom0 scripts are in the proof kit: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/kit):
1. Map a normal 400x300 window and minimize it (the window manager keeps it framed).
2. Send MSG_UNMAP.
3. In one write, send MSG_MAP (override_redirect=0), MSG_UNMAP, MSG_MAP (override_redirect=1).
4. Send MSG_CONFIGURE for 600x450 at 0,0.

Expected (observation): either a managed window with its full frame and title, or an unframed override-redirect window with the border in the qube's colour.
Actual (observation): the window is override-redirect inside the frame and covers the title text and three sides of the frame.

Numbers (from the proof page, bare-metal Qubes OS 4.3.2, builds of main): minimized case 5 of 5 tries with xfwm4; a timing variant without minimizing (MSG_MAP, MSG_UNMAP, a wait of 0.5 to 10 ms, MSG_MAP with override-redirect, MSG_CONFIGURE) 90 of 105 tries with xfwm4 and 90 of 105 with i3. With the PR's revision: 0 in each. Earlier run on the installed 4.3.18 and 4.3.20 packages: 5 of 5 each.
Workaround: qvm-features <qube> gui-override-redirect disabled (0 of 5 in the earlier run).
Affected releases: R4.3 (4.3.18-1, 4.3.20-1 and main tested). Other releases not tested.
Fix: QubesOS/qubes-gui-daemon#193.
Proof page (screenshots of the whole dom0 screen, logs, kit): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md
Screenshot to embed (whole dom0 screen, main build, after the qube's move to 600x450 at 0,0; its green window covers the title bar):
https://github.com/faycalbaklouti/qubes-os-security-lab/raw/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/screenshots/main-min-4-configure-600x450.png
Not tested: KWin and other window managers; a GuiVM other than dom0; a full attack that paints a fake title bar.
Disclosure sentence facts: the AI found the bug, ran the tests on the bare-metal system, checked the screenshots and wrote this text; a person did not re-run the steps by hand.
