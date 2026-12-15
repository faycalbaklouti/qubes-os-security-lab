# PoC files for the KDE prompt result

- `scripts/u65att.c`: the test client that runs as the ordinary user in the compromised qube. It is the
  Xfce runs' client with two options: `--no-fallback` (cover only after a real focus change) and
  `--cover-on-focusout N` (cover at the N-th focus change, for the two-call case). Built in a Fedora 44
  container: `gcc -O2 -Wall -Wextra -Werror -o u65att u65att.c -lX11` (sha256
  `523044d987147792af198d8ab412810d8adfa6f36744f5a38c03101f9df0ea6d`).
- `scripts/u65run.py`, `u65mon.py`, `u65atspi.py`, `batch.sh`: the dom0 runner and recorder (run as root
  in dom0 with `TRIALS=<list> bash batch.sh`); `restart_agent.sh` restarts `qrexec-policy-agent` with the
  session's environment for the first-prompt case.
- `scripts/ktrials*.json`: the trial lists of the five rounds; `u65analyse.py`, `covergap.py`,
  `drawdelay.py`: the per-trial analysis, the focus-to-cover gap and the prompt drawing times.
- Logs of every trial: `../../evidence/runs/<round>/<trial>/`, each round with `analysis.txt`.
- The video and captures: `../../proof-for-publish/QubesOS__qubes-desktop-linux-kde__kde-plasma-dom0-checks/media/`.

How to reproduce by hand: see the proof folder README, section "How to reproduce the prompt result".
