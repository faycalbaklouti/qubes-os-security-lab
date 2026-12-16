`qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on every window of the qube. With a long list, qubes-guid aborts in `malloc()` before showing any of the qube's windows.

`parse_cmdline_prop()` allocates 4 bytes per value but stores a `long`, as Xlib expects for format-32 properties. On 64-bit systems each value takes 8 bytes, so the loop writes past the end of the buffer. Allocate `sizeof(*value_c)` per value, as the adjacent atom branch does with `sizeof(Atom)`.

An empty item (`c:1,,2`) still aborts qubes-guid via `assert()`, so this PR doesn't fix the linked issue.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11330

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
