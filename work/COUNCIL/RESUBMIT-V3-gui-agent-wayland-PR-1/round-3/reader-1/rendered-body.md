When a Wayland app's write to the clipboard pipe pauses just after the compositor has grown its buffer, Ctrl+Shift+C can put bytes the app never wrote into the Qubes clipboard or abort the compositor, closing all the qube's windows.

`wl_array_add()` counts the newly allocated space in the array's size. On `EAGAIN` from `read()`, the handler returns with that space counted as data. The next call appends after it. The GUI daemon receives the unwritten bytes as clipboard data. If the inflated size is over `MAX_CLIPBOARD_MESSAGE_SIZE`, the assertion at the next call aborts the compositor.

After growing the array, restore the size to the number of bytes read so far.

[collapsed: Testing and verification]

[collapsed: Decisive lines from the log]

Fixes QubesOS/qubes-issues#11388

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS, with no step done by hand.
