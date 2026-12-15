#!/bin/bash
# EXP-U11 helpers (perf2bm dom0). Only touches e2e-u11-* qubes.
Q=/root/e2e/L7/qw
W=e2e-u11-win
S=e2e-u11-snd
snd_put() { # snd_put <dom0 file> <name in snd home>
  cat "$1" | $Q qvm-run -q --pass-io $S "cat > $2"
}
snd() { # run a shell command in the sender qube
  $Q qvm-run -q --pass-io $S "$1"
}
wps() { # wps < script.ps1 : run PowerShell in the Windows qube (script delivered through qubes.Filecopy from snd)
  local n="u11-$(date +%s%N).ps1"
  $Q qvm-run -q --pass-io $S "mkdir -p ~/wps && cat > ~/wps/$n && qvm-copy-to-vm $W ~/wps/$n >/dev/null 2>&1; rm -f ~/wps/$n"
  $Q qvm-run --pass-io $W "powershell -NoProfile -ExecutionPolicy Bypass -File %USERPROFILE%\\Documents\\QubesIncoming\\$S\\$n & del %USERPROFILE%\\Documents\\QubesIncoming\\$S\\$n" 2>&1 | sed "1,4d"
}
