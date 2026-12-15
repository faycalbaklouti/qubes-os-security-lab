#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/UNBLOCK-VNC/src/qubes-gui-agent-linux || exit 1
echo "### upstream freshness, $(date -u +%FT%TZ)"
echo "\$ git ls-remote https://github.com/QubesOS/qubes-gui-agent-linux.git refs/heads/main"
git ls-remote https://github.com/QubesOS/qubes-gui-agent-linux.git refs/heads/main
echo "\$ git log -2 --format='%H %an %ad %s' --date=iso"
git log -2 --format='%H %an %ad %s' --date=iso
echo "\$ git show HEAD~1:appvm-scripts/usrbin/qubes-run-x11vnc | sha256sum   (upstream main)"
git show HEAD~1:appvm-scripts/usrbin/qubes-run-x11vnc | sha256sum
echo "\$ diff -u <upstream main file> raw/installed-qubes-run-x11vnc   (file in qubes-gui-vnc-4.3.21-1.fc44)"
diff -u <(git show HEAD~1:appvm-scripts/usrbin/qubes-run-x11vnc) ../../raw/installed-qubes-run-x11vnc
echo "diff exit code: $?"
echo "\$ git log -3 --format='%h %ad %s' --date=short HEAD~1 -- appvm-scripts/usrbin/qubes-run-x11vnc   (shallow clone: only the tip is available)"
git log -3 --format='%h %ad %s' --date=short HEAD~1 -- appvm-scripts/usrbin/qubes-run-x11vnc
