When kloak starts on a Wayland session, a newline in the compositor's runtime dir or socket name adds an extra `NAME=value` line to the environment that `kloak.service` starts kloak with. The cause is in `find_wl_compositor`. It writes the chosen pair to `/run/kloak_wl_compositor_data`, which the service reads as an `EnvironmentFile`. It also accepted any non-empty runtime dir and any socket name starting with `wayland-`.

With this change, the scanner only keeps an absolute runtime dir made of `[A-Za-z0-9._/-]` and a socket named `wayland-[A-Za-z0-9._-]+`. It skips other entries the same way it skips other unusable candidates, and it goes on to the next socket. I used an allow-list because it is simpler than following systemd's `EnvironmentFile` quoting rules.

One limitation: socket names outside the allow-list, such as `wayland-seat@1`, are now skipped too. The compositors the scanner knows use libwayland's `wayland-N` names.


<details><summary><strong>Testing and verification</strong></summary>

I tested on a Debian 13.8 KVM guest with labwc on tty1 and the kloak AppArmor profiles enforcing. I installed kloak built from master bf7ab356, then from this commit, then from master again. On master, a newline in the socket name wrote an extra line to `/run/kloak_wl_compositor_data`, and a newline in `XDG_RUNTIME_DIR` did the same with the scanner's profile in complain mode. With this commit, the file is not written in either case. With the real labwc, both alone and running next to both hostile sockets, kloak still picks `wayland-0`, holds the keyboard and passes typed text to a foot terminal. I didn't test a physical keyboard, VT switching or multi-seat; a uinput keyboard stood in for real hardware. Full logs: PROOF_URL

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
