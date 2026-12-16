On Xfce, the default Qubes desktop, the keyboard shortcut doesn't open the credential menu. xfwm4 sets two values for `_NET_ACTIVE_WINDOW` on the root window. `get_id` takes the last one, `0x0`. The script then finds no qube and never calls `qvm-run`.

Use the first window id instead. i3 supplies only one.

[collapsed: Testing and verification]

[collapsed: Xfce, upstream script (bash -x)]

[collapsed: Xfce, this branch (bash -x), then Return in the rofi prompt]

[collapsed: i3 under Xvfb, Fedora 44 container (qvm-run stubbed)]

Fixes #10

Written with AI assistance: n1ete reported the problem in #10, Claude Opus 5.5 wrote the patch and this description, and AI agents ran the tests on real Qubes OS 4.3.2 hardware and in a Fedora 44 container; the proof page lists the model for each step.
