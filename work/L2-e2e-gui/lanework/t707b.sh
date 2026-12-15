#!/bin/bash
# #707 rerun with an exact base: release4.3 (4.3.48) DEB vs release4.3 + PR DEB, both built in the same trixie container
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-deb e2e-l2-debapp"
T=e2e-l2-deb; Q=e2e-l2-debapp; S=$B/shots/707; mkdir -p $S
hdr "qubes-core-agent-linux#707 head 584cd3007b7d (cherry-picked onto release4.3 as ca9f081c), base release4.3 e1cf5585"
inst(){ qvm-start -q $T; tar -C $B/debs/$1 -cf - qubes-core-agent_4.3.48-1_amd64.deb | qvm-run -p -u root --no-gui $T "mkdir -p /root/d/$1 && cd /root/d/$1 && tar -xf - && dpkg -i qubes-core-agent_4.3.48-1_amd64.deb 2>&1 | tail -1; dpkg -l qubes-core-agent | grep ^ii | awk '{print \$2, \$3}'; sha256sum qubes-core-agent_4.3.48-1_amd64.deb; ls /etc/qubes/autostart/print-applet.desktop.d/ 2>&1"; qvm-shutdown --wait $T; }
check(){ qvm-start -q $Q; sleep 25
  echo "   [$1] cups service: $(qvm-service $Q cups 2>/dev/null || echo unset); /run/qubes-service/cups: $(qvm-run -p --no-gui $Q 'ls /run/qubes-service/cups 2>&1')"
  echo "   [$1] applet processes: $(qvm-run -p --no-gui $Q 'pgrep -af "system-config-printer/applet.py" | cut -c1-90' || true)"
  echo "   [$1] applet RSS: $(qvm-run -p --no-gui $Q 'for p in $(pgrep -f system-config-printer/applet.py); do grep VmRSS /proc/$p/status; done')"
  bash $B/shot.sh $S/707b-$1.png; qvm-shutdown --wait $Q; }
qvm-service $Q cups --default
echo; echo "######## base: release4.3 DEB (caar43)"; inst caar43; check base-cupsoff
echo; echo "######## PR: release4.3 + PR DEB (caabp707)"; inst caabp707; check pr-cupsoff
echo; echo "######## regression: PR, cups service on"; qvm-service $Q cups on; check pr-cupson; qvm-service $Q cups --default
