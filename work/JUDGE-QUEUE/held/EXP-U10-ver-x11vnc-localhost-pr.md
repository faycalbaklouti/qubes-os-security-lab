# HELD: EXP-U10-ver-x11vnc-localhost-pr (QubesOS/qubes-gui-agent-linux)

Judge lane: JQ19-U10, 2026-12-12. Decision: hold. Nothing posted. Proof stays published:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/ea55eb7c9d16a57f56039d0b236322a267042be4/proofs/QubesOS__qubes-gui-agent-linux__x11vnc-localhost/README.md

## Why held

Queue load is fine here (1 open PR from us, #280, no maintainer reaction yet), and the `-localhost` line is a cheap
review. It is held for proof and scope, not pacing:

1. Container-only (rule 6a). Tested in a Fedora 41 container with Xvfb, not in a booted `sys-gui-vnc`. The one
   thing a maintainer needs to know is that `qvm-connect-tcp`/`qubes.ConnectTCP` to `sys-gui-vnc:5900` still
   works with x11vnc bound to 127.0.0.1/::1 under the real lightdm unit and SELinux `runcon -t xserver_t`. That
   was not run. `sys-gui-vnc` setup is also known-fragile (open qubes-issues#9572), so a live run is the bar.
2. Two unrelated changes in one 2-line PR. The `xorg.conf.backup_guivm_vnc` guard is a separate fix with its own
   edge case (a stale backup from an unclean stop would be restored over later admin edits). Split it or drop it.
3. Impact needs an admin action: default `sys-gui-vnc` has `netvm=""`. Correct tag is `[bug:low]`; the body's
   framing (doc promises `localhost:5900`) is the right one and should lead.

## Unblock criteria

- Live run in a throwaway `sys-gui-vnc` (salt `qvm.sys-gui-vnc` on a nested lab or perf host): stock `ss -ltnp`
  shows `0.0.0.0:5900`; patched shows `127.0.0.1:5900` and `[::1]:5900`; from another qube
  `qvm-connect-tcp 5900:sys-gui-vnc:5900` plus a VNC client reaches the login screen (full-screen screenshot of the
  VNC view); with a NetVM attached, a connect from the NetVM side is refused with the patch.
- PR then carries only the `-localhost` line, title
  `qubes-gui-vnc: bind x11vnc to localhost as documented [bug:low]`, live trace in one fold. The backup guard can
  follow later as its own tiny PR if still wanted.

## Note (background search, same day)

No earlier live sys-gui-vnc run exists under /srv/qubes-lab/runs; only clones of ben-grande/qusal with its own salt/sys-gui-vnc formula. The live run in the unblock criteria still has to be built from scratch (qusal formula or upstream qvm.sys-gui-vnc).
