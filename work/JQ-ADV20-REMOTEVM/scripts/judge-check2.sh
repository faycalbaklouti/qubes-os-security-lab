#!/bin/bash
set -u
J=/srv/qubes-lab/runs/completion-20261212/JQ-ADV20-REMOTEVM; L=/srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM
cd $J/work/qrexec
echo "== utils.uuid_to_name"; awk '/^def uuid_to_name/,/^def [a-z_]+\(/' qrexec/utils.py | head -30
echo "== daemon requested_target use (1190-1230)"; sed -n '1190,1232p' daemon/qrexec-daemon.c
echo "== libqrexec exec.c 165-215"; sed -n '165,215p' libqrexec/exec.c
echo "== doc/qrexec-remotevm.rst transport script parts"; grep -n "SSHProxy\|QREXEC_REQUESTED_TARGET\|QREXEC_SERVICE_ARGUMENT\|transport\|relay" doc/qrexec-remotevm.rst | head -40
echo "== test_134 context"; grep -n "def test_13[0-9]" qrexec/tests/policy/parser.py
echo "== proof folder (lane copy)"; ls -R $L/proof/QubesOS__qubes-core-qrexec__remotevm-transport-target | head -60
echo "== rpms kept?"; find $L -name '*.rpm' | head; 
echo "== rerun kit"; ls -la $L/proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/rerun-kit 2>/dev/null
