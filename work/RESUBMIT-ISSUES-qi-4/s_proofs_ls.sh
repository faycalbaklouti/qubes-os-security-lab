#!/bin/bash
cd /srv/qubes-lab/tracker || exit 1
echo "HEAD: $(git rev-parse HEAD) $(git log -1 --format=%cI)"
git status --short | head -5
for d in QubesOS__qubes-issues__11373 QubesOS__qubes-core-admin__1016 QubesOS__qubes-core-admin-linux__253 QubesOS__qubes-core-qubesdb__89 \
         QubesOS__qubes-issues__11374 QubesOS__qubes-core-admin__1017 \
         QubesOS__qubes-issues__11375-11376 QubesOS__qubes-core-agent-linux__710 QubesOS__qubes-core-agent-linux__711 \
         QubesOS__qubes-issues__11377-11378 QubesOS__qubes-issues__11378 QubesOS__qubes-core-qrexec__261 QubesOS__qubes-core-qrexec__262 \
         QubesOS__qubes-issues__11379 QubesOS__qubes-app-linux-usb-proxy__65 \
         QubesOS__qubes-issues__11380-11381 QubesOS__qubes-video-companion__48 QubesOS__qubes-video-companion__49; do
  echo "=== proofs/$d  (last commit: $(git log -1 --format='%H %cI' -- proofs/$d 2>/dev/null))"
  ls -la proofs/$d 2>/dev/null | tail -n +2 | awk '{print "   " $5 " " $9}' | head -40
done
ls proofs | grep -E "1137|1138" 
ls traces | grep -E "^66|^6[0-9]" | head
