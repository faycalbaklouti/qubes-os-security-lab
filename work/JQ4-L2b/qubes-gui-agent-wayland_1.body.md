`qubes_on_clipboard_data()` advances `clipboard_data->size` via `wl_array_add()` before non-blocking `read()`, leaking uninitialized compositor heap bytes into `MSG_CLIPBOARD_DATA` when `read()` returns `EAGAIN` before `EOF` (and aborting at 32,756 bytes). Also fixes 0-byte `memcpy` UB in `qubes_data_source.c` and NULL `parent` dereference in `qubes_xwayland.c`.

Advance `size` only by bytes actually read.

Tested with `-Wall -Wextra -Werror -fsanitize=address,undefined` pre-fix FAIL -> post-fix PASS harness covering partial reads, `EAGAIN`, and `EOF`.

Fixes QubesOS/qubes-issues#11388

Written with AI assistance.
