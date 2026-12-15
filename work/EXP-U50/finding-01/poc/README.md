Scripts as run on the bare-metal test host (paths under /root/e2e/EXP-U50 and /var/tmp/e2e-exp-u50).

- dom0/: u50att.c (test client run in the compromised qube; build with gcc -O2 -Wall -Wextra -o u50att u50att.c -lX11),
  u50mon.py (frames, stacking, focus, XTEST input in the session that shows the prompt), u50atspi.py (prompt state via AT-SPI),
  u50run.py with trials*.json (dom0 runs), batch.sh, setup_qubes.sh, analyse.py (coverage at each key press), make_video.py.
- desktops/: desk.py (i3 and AwesomeWM pass: install under LOCK, windows, titles, prompt trials, #193 sequence, removal), t42_dom0_measure.py.
- gui-domain/: gui_setup.sh, the policy file plus gui_policy_rwx.sh (scoped local-rwx admin rights), gui_session.sh, resolve-gui.sh and
  swap-guid.sh (package set resolved in a Fedora 44 container), g50run.py with gtrials.json (prompt trials in the GUI domain).
  gui_session.sh's openssl call failed in the template (no openssl); the lock-screen password hash was generated outside and set with usermod -p.

How to reproduce by hand: see ../../proof-for-publish/QubesOS__qubes-core-qrexec__prompt-hidden-by-qube-popup/README.md.
