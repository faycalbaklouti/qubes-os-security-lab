#!/bin/bash
# #707 with an exact base: two fresh clones of the debian-13-xfce template, one with the release4.3 (4.3.48) qubes-core-agent DEB,
# one with release4.3 + PR; an AppVM on each; cups service off (default), then on for the PR one
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-debtb e2e-l2-debtp e2e-l2-debab e2e-l2-debap"
S=$B/shots/707; mkdir -p $S
hdr "qubes-core-agent-linux#707 head 584cd3007b7d (cherry-picked onto release4.3 as ca9f081c), base release4.3 e1cf5585"
for p in b:caar43 p:caabp707; do t=e2e-l2-debt${p%%:*}; a=e2e-l2-deba${p%%:*}; d=${p##*:}
  qvm-ls --raw-list | grep -qx $t || { qvm-clone -q debian-13-xfce $t; qvm-prefs $t netvm ""; }
  qvm-ls --raw-list | grep -qx $a || qvm-create -q --class AppVM --template $t --label orange --property netvm="" $a
  qvm-start -q $t; tar -C $B/debs/$d -cf - qubes-core-agent_4.3.48-1_amd64.deb | qvm-run -p -u root --no-gui $t "mkdir -p /root/d && cd /root/d && tar -xf - && dpkg -i qubes-core-agent_4.3.48-1_amd64.deb 2>&1 | tail -1; dpkg -l qubes-core-agent system-config-printer | grep ^ii | awk '{print \$2, \$3}'; sha256sum qubes-core-agent_4.3.48-1_amd64.deb; ls /etc/qubes/autostart/print-applet.desktop.d/ 2>&1"
  qvm-shutdown --wait $t
done
check(){ # $1 appvm $2 tag
  qvm-start -q $1; sleep 25
  echo "   [$2] cups service: $(qvm-service $1 cups 2>/dev/null || echo unset); /run/qubes-service/cups: $(qvm-run -p --no-gui $1 'ls /run/qubes-service/cups 2>&1')"
  echo "   [$2] drop-in: $(qvm-run -p --no-gui $1 'cat /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf 2>&1 | tr "\n" " "')"
  echo "   [$2] applet processes: $(qvm-run -p --no-gui $1 'pgrep -af "system-config-printer/applet.py" | cut -c1-90' || true)"
  echo "   [$2] applet RSS: $(qvm-run -p --no-gui $1 'for p in $(pgrep -f system-config-printer/applet.py); do grep VmRSS /proc/$p/status; done')"
  bash $B/shot.sh $S/707c-$2.png; qvm-shutdown --wait $1; }
echo; echo "######## base (release4.3 DEB), cups service off"; check e2e-l2-debab base-cupsoff
echo; echo "######## PR (release4.3 + PR DEB), cups service off"; check e2e-l2-debap pr-cupsoff
echo; echo "######## regression: PR, cups service on"; qvm-service e2e-l2-debap cups on; check e2e-l2-debap pr-cupson; qvm-service e2e-l2-debap cups --default
