# HELD: UNBLOCK-VNC-x11vnc-localhost-pr (QubesOS/qubes-gui-agent-linux, new PR)

Judge lane: JQ-VNC, 2026-12-13 00:10 UTC. Decision: hold. Nothing was posted, no fork branch was pushed.
Failed gate: rule 7g (non-security finding from code analysis, no user report).
This record supersedes `held/EXP-U10-ver-x11vnc-localhost-pr.md`. Its two unblock criteria (live run, 1-line scope)
are now met, so the only reason left to hold is 7g.

## Decision

The 1-line `-localhost` change is correct, minimal and proven end to end. But it is hardening, not a security fix,
and no user or maintainer has reported the problem. marmarek's qubes-devel steer keeps such findings in our tracker
instead of the review queue. We already have 101 open PRs across QubesOS, so that steer applies here in full.

## Gate 1: security or hardening? Priority call: `[bug:low]`

- Attacker: only something on sys-gui-vnc's network side, meaning its NetVM or whatever that NetVM forwards.
- Default setup exposes nothing. The salt formula sets `netvm: ""` (qvm/sys-gui-vnc.sls on main), and the GUI
  domain doc says "each GUI domain has no NetVM".
- With a NetVM attached, the qube's own input firewall (policy drop) still drops the connection. Stock run in the
  proof: `connect 10.137.0.24:5900 FAILED: timed out`, input-drop counter 0 -> 7 packets.
- The listener is reachable only after the admin also opens TCP 5900 in sys-gui-vnc's input firewall. That is two
  deliberate admin steps, and the second one exists only to serve VNC to the network. The doc already warns:
  "Anyone who can reach the VNC server, can take over the control of the Qubes OS machine", and calls the setup
  "useful only for purely testing machine".
- `-localhost` adds no authentication. The documented remote path (sys-remote plus `qvm-connect-tcp`, with socat on
  `0.0.0.0:5900` in sys-remote) stays password-less VNC either way. The gain is defence in depth: the GUI domain
  itself never accepts network connections, as the doc describes.
- No isolation break was demonstrated in a default or documented setup. So the kind is `bug` and the priority is
  `low`, the same call as the lane and the earlier judge. It is not `sec`, so the 7g security exemption does not apply.

## Gate 1: user reports (none found)

Searched 2026-12-13 between 00:00 and 00:10 UTC.

- GitHub search API: `sys-gui-vnc` in qubes-issues (28 issues); `x11vnc` in org:QubesOS (6 issues, 1 PR);
  `vnc 5900`, `vnc localhost`, `vnc password`, `qubes-run-x11vnc` (issues and PRs); `gui-vnc` and `sys-gui-vnc` PRs;
  `vnc` in qubes-gui-agent-linux (the repo has no issues). I scanned the full text and comments of qubes-issues
  #10025, #9572, #9276, #9301, #6426, #3267, #1153, #9308, #9309 and #6740 for lines about listen addresses, 5900,
  localhost, NetVM, firewall or passwords. None of them is about the listen address. The #10025 reporter connects
  the documented way (`qvm-connect-tcp` from sys-remote, then `localhost:5900`).
- qubes-gui-agent-linux#135 (Implement VNC GuiVM, 2021): the review never discussed the listen address. The options
  were picked as a "bare minimum", and the script still says "WIP: Ensure to have the good set of x11vnc options."
- Qubes forum, Discourse search API, 9 queries: `sys-gui-vnc`, `sys-gui-vnc 5900`, `x11vnc`, `sys-gui-vnc network`,
  `sys-gui-vnc netvm`, `gui-vnc localhost`, `vnc 0.0.0.0`, `sys-gui-vnc firewall`, `x11vnc localhost`. Seven threads
  read: t25269 (how to secure sys-gui-vnc), t38172, t27443, t27884 (qubes-users mirror), t30755, t26775 post 9
  (solene) and t29863 post 1 (ddevz). No report. Every user who describes a setup uses `qubes.ConnectTCP` from another
  qube. solene runs socat in a VPN qube; ddevz writes "By default, sys-gui-vnc does not allow remote control from
  over the network." `-localhost` keeps all of these setups working.
- Web search for qubes-users: only the "Connecting VNC to dom0" thread, which quotes the doc. No report.

## Gate 2: maintainer view (would pass, recorded for later)

- This is the smallest idiomatic fix. x11vnc's `-localhost` implies `-listen localhost` and `::1` (man page), which
  the live run confirmed (`127.0.0.1:5900`, `[::1]:5900`). The change stays inside `guivm_vnc()` in
  `appvm-scripts/usrbin/qubes-run-x11vnc`, which lightdm's `ExecStartPost` drop-in starts. The `qubes-gui-vnc` RPM
  needs no change. Upstream main is still `2ff799ab8542` and still has the stock `OPTIONS_VNC` line (checked 00:10 UTC).
- No more general small fix exists. The script has no hook for user-supplied x11vnc options (fepitre in #135: "We
  would need to let the user possibly extend that somehow"). Adding one is a design call for the maintainers, not
  part of this PR.
- Behaviour change: setups that attach a NetVM and open 5900 in the qube's firewall lose direct access and have to
  use `qvm-connect-tcp`. The planned body says so.
- Duplicates and conflicts: none. The repo has 13 open PRs. Only #232 (marmarek, GPU auto-add) touches a VNC file,
  and only `xorg-qubes-x11vnc.conf.template`.
- Pacing: we have 1 open PR in this repo (#280: no comments, no review decision) and 101 open PRs across QubesOS.

## Gate 3: proof and body (the proof passes; the text needs small fixes if it is ever sent)

- Proof: a live run on Qubes OS 4.3.2 (nested lab) with fresh boots, stock vs patched, SELinux enforcing and
  full-screen PNGs. It is published at tracker commit c2bd812b0426 and renders.
- Fixes to apply to `UNBLOCK-VNC/planned/pr-qubes-gui-agent-linux-x11vnc-localhost.md` before sending:
  1. Title: "as documented" overstates the doc. The doc says the server "is running on localhost:5900", which is
     true today too; it doesn't promise loopback only. Use
     `qubes-gui-vnc: make x11vnc listen on localhost only [bug:low]`.
  2. Lead: say that VNC still has no password and the doc's warning still applies. What changes is that the GUI
     domain no longer accepts network connections itself.
  3. Add one line above the "After" fold. The `qubes.FeaturesRequest ... Data vchan connection failed` lines come
     from dnf's post-install hook when `patch` was installed in the throwaway template, and are unrelated to the change.
  4. Commit: sign it with C639016166787AC6 on a topic branch of the fork. The author is already the faycalbaklouti
     noreply address.

## What would unblock it

- A user report (qubes-issues, forum or mailing list) that sys-gui-vnc's VNC server is reachable from the network
  or listens on all interfaces, or a maintainer asking for the change. Then send it as `[bug:low]` with the fixes
  above and `Related to` the report.
- Or a demonstrated security impact in a default or documented setup, such as another qube or the network reaching
  5900 without the admin opening the firewall. The live run showed the opposite, so this isn't expected.
- Until then, the finding, patch and proof stay public in the tracker (proof at c2bd812b0426).

Lane dir: `/srv/qubes-lab/runs/completion-20261212/JQ-VNC/` (SUMMARY.md, STATUS).
