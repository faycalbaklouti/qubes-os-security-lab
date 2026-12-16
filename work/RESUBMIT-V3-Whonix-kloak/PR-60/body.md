On Wayland, a newline in the compositor's runtime dir or socket name adds a `NAME=value` line to kloak's startup environment. `find_wl_compositor` accepted any non-empty runtime dir and any socket name starting with `wayland-`. It writes the pair to `/run/kloak_wl_compositor_data`. `kloak.service` reads that file as an `EnvironmentFile`.

The scanner now keeps only an absolute runtime dir made of `[A-Za-z0-9._/-]` and a socket named `wayland-[A-Za-z0-9._-]+`. It silently skips other entries and scans the next socket. An allow-list is simpler than following systemd's `EnvironmentFile` quoting rules.

This also skips socket names like `wayland-seat@1`. The compositors the scanner knows use libwayland's `wayland-N` names.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a Debian 13.8 KVM guest with labwc on tty1 and the kloak AppArmor profiles enforcing. I installed kloak built from master bf7ab356, then from this commit, then from master again. On master, a newline in the socket name wrote an extra line to `/run/kloak_wl_compositor_data`, and a newline in `XDG_RUNTIME_DIR` did the same with the scanner's profile in complain mode. With this commit, the file is not written in either case. With real labwc alone or alongside both hostile sockets, kloak still picks `wayland-0`, holds the keyboard and passes typed text to a foot terminal. I used a uinput keyboard. I didn't test a physical keyboard, VT switching or multi-seat. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Whonix__kloak__60-r2/README.md

</details>

<details><summary>Decisive lines</summary>

```text
# master bf7ab356, newline in the socket name (AppArmor enforcing)
KLOAK_WL_INJECTED=from-wayland-socket$
# master bf7ab356, newline in XDG_RUNTIME_DIR
KLOAK_XDG_INJECTED=from-user-xdg$
# this commit, both cases
NOT_WRITTEN (/run/kloak_wl_compositor_data absent)
# this commit, real labwc plus both hostile sockets on tty1
WAYLAND_DISPLAY=wayland-0
GRAB_CHECK: EBUSY ([Errno 16] Device or resource busy), kloak holds the keyboard
typed text seen by foot: 'hello\n'
```

</details>

Fixes #59

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no step checked by hand.
