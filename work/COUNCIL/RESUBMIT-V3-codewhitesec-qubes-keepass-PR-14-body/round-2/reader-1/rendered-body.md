The credential menu keyboard shortcut fails on Xfce, the default Qubes desktop. xfwm4 sets two values for `_NET_ACTIVE_WINDOW` on the root window. `get_id` takes the last, `0x0`. The script then finds no qube and never calls `qvm-run`.

Use the first window ID. i3 supplies only one.

[collapsed: Testing and verification]

[collapsed: Xfce, upstream script (bash -x)]

[collapsed: Xfce, this branch (bash -x), then Return in the rofi prompt]

[collapsed: i3 under Xvfb, Fedora 44 container (qvm-run stubbed)]

Fixes #10

Written with AI assistance: n1ete reported the problem in #10, and AI models wrote the patch and this description and ran the tests, with the model for each step on the proof page.
