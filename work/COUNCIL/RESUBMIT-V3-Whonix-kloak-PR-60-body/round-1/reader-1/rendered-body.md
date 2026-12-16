On Wayland, a newline in the compositor's runtime dir or socket name adds a `NAME=value` line to kloak's startup environment. `find_wl_compositor` accepted any non-empty runtime dir and any socket name starting with `wayland-`. It writes the pair to `/run/kloak_wl_compositor_data`. `kloak.service` reads that file as an `EnvironmentFile`.

The scanner now keeps only an absolute runtime dir made of `[A-Za-z0-9._/-]` and a socket named `wayland-[A-Za-z0-9._-]+`. It silently skips other entries and scans the next socket. An allow-list is simpler than following systemd's `EnvironmentFile` quoting rules.

This also skips socket names like `wayland-seat@1`. The compositors the scanner knows use libwayland's `wayland-N` names.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #59

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no step checked by hand.
