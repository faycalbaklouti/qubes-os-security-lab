# FACTS: Whonix/kloak#60 (revision of 16 Dec 2026)

Kind and priority: `[bug:low]` (as filed; the judge of the #59 edit agreed: an extra
environment line was shown, no effect beyond it under the shipped AppArmor profiles).
No security claim in the text.

## Symptom (V)

When kloak starts, a newline in the Wayland compositor's runtime dir or socket name adds
an extra `NAME=value` line to the environment that `kloak.service` starts kloak with.

## Who and when (V)

A local Wayland session on a VT (labwc, sway and the other compositors the scanner knows)
where some process on the active VT, named like a known compositor, has a runtime dir or
listens on a socket whose name holds a newline. Qubes OS doesn't use kloak this way
(`kloak.service` points Qubes users to Qubes Event Buffering).

## Cause (V)

`find_wl_compositor` (runs as root in `ExecStartPre`) collects candidate runtime dirs from
the compositors' environment and candidate socket names from those dirs, and writes the
chosen pair to `/run/kloak_wl_compositor_data`, which `kloak.service` reads as an
`EnvironmentFile`. The two collection loops accept any non-empty runtime dir and any
socket name starting with `wayland-`, newlines included.

## Change (V)

The two collection loops only keep an absolute runtime dir made of `[A-Za-z0-9._/-]` and
a socket named `wayland-[A-Za-z0-9._-]+`. Other entries are skipped silently, like the
loops' other unusable candidates, and the scan goes on to the next socket.

## Why this design (V, one sentence if asked)

The check sits where the candidates are collected, so there is no second place deciding
which values are usable, and a bad entry doesn't stop the scan. An allow-list is simpler
than following systemd's EnvironmentFile quoting rules (quotes, backslashes, whitespace).

## Verification (T, plus one plain fold of decisive lines)

- Where: Debian 13.8 KVM guest, kernel 6.12.121+deb13-amd64, labwc 0.8.3-1 on tty1,
  AppArmor 4.1.0-1 with the kloak, kloakwl and find_wl_compositor profiles enforcing.
  kloak 0.9.2-1 built as a .deb from master bf7ab356 and from the PR commit, installed in
  the guest. Three arms: base, PR, base again (revert). Run 16 Dec 2026.
- Before (base and revert): a newline in the socket name writes the extra line
  `KLOAK_WL_INJECTED=from-wayland-socket` (profiles enforcing); a newline in
  `XDG_RUNTIME_DIR` writes `KLOAK_XDG_INJECTED=from-user-xdg` (scanner profile in
  complain mode).
- After (PR): the file is not written in either case
  (`NOT_WRITTEN (/run/kloak_wl_compositor_data absent)`, journal
  `No Wayland compositors found on active VT!`).
- Regression: real labwc on tty1 gives the clean three-line file, kloak holds the uinput
  keyboard (`EBUSY`) and `hello` typed on it reaches a foot terminal. With both hostile
  listeners running next to the real labwc in the same tty1 session, the PR package still
  picks `wayland-0`, writes the clean file, holds the keyboard and passes `hello` to foot.
  A fake compositor on a named socket `wayland-labwc` is still picked.
- One base run of the mixed case found the keyboard free at the check while the file was
  clean; the revert run of the same base package held it (start-up timing, on the base
  package only). Said on the proof page.
- Lint on the file: py_compile, bandit (8 Low, same as base), black and pylint unchanged.
- kloak keeps its tests in the separate dist-ai repository (its AGENTS.md), so the PR
  has one fix commit and no test commit.
- Proof link: PROOF_URL (folder Whonix__kloak__60-r2).

Decisive lines for the fold:

```text
# base bf7ab356, newline in the socket name (AppArmor enforcing)
KLOAK_WL_INJECTED=from-wayland-socket$
# base bf7ab356, newline in XDG_RUNTIME_DIR
KLOAK_XDG_INJECTED=from-user-xdg$
# PR, both cases
NOT_WRITTEN (/run/kloak_wl_compositor_data absent)
# PR, real labwc plus both hostile listeners on tty1
WAYLAND_DISPLAY=wayland-0
GRAB_CHECK: EBUSY ([Errno 16] Device or resource busy), kloak holds the keyboard
typed text seen by foot: 'hello\n'
```

## Limits (T)

- Names outside the allow-list are now skipped too, for example `wayland-test+1` or
  `wayland-seat@1`. The compositors the scanner knows use libwayland's `wayland-N` names,
  and the shipped AppArmor profile only lets the scanner read `/run/user/*/wayland-*`.
- The runtime-dir case needs the scanner's AppArmor profile in complain mode (or no
  AppArmor) to show the extra line on the base; the socket-name case shows it with all
  three kloak profiles enforcing.
- Not tested: a physical keyboard, VT switching, multi-seat. A uinput keyboard on tty1
  stood in for real hardware.

## References

- Fixes #59.
