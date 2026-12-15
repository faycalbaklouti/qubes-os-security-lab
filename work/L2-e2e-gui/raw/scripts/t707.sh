#!/bin/bash
# #707 printer applet autostart in a Debian 13 GUI qube: stock qubes-core-agent vs release4.3 + PR (DEB built from bp707)
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-deb e2e-l2-debapp"
T=e2e-l2-deb; Q=e2e-l2-debapp; S=$B/shots/707; mkdir -p $S
hdr "qubes-core-agent-linux#707 head 584cd3007b7d (cherry-picked onto release4.3 as ca9f081c)"
qvm-ls --raw-data --fields name,class,template | grep -E "^($T|$Q)\|"
qvm-start -q $T 2>/dev/null
qvm-run -p -u root --no-gui $T 'cat /etc/debian_version; dpkg -l qubes-core-agent system-config-printer 2>/dev/null | grep ^ii | awk "{print \$2, \$3}"; ls -la /etc/xdg/autostart/print-applet.desktop; ls /etc/qubes/autostart/ | grep -i print || echo "no print-applet drop-in in /etc/qubes/autostart"'
qvm-shutdown --wait $T
check(){ # $1 tag
  qvm-start -q $Q; sleep 25
  echo "   [$1] cups service: $(qvm-service $Q cups 2>/dev/null || echo unset); /run/qubes-service/cups: $(qvm-run -p --no-gui $Q 'ls /run/qubes-service/cups 2>&1')"
  echo "   [$1] applet processes: $(qvm-run -p --no-gui $Q 'pgrep -af "system-config-printer/applet.py" | cut -c1-90' || true)"
  echo "   [$1] applet RSS: $(qvm-run -p --no-gui $Q 'for p in $(pgrep -f system-config-printer/applet.py); do grep VmRSS /proc/$p/status; done')"
  echo "   [$1] drop-in: $(qvm-run -p --no-gui $Q 'cat /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf 2>/dev/null | tr "\n" " " || echo none')"
  bash $B/shot.sh $S/707-$1.png
  qvm-shutdown --wait $Q
}
echo; echo "######## stock qubes-core-agent in the template, cups service off (default)"; check stock-cupsoff
echo; echo "######## PR DEB installed in the template"
qvm-start -q $T; tar -C $B/debs/caabp707 -cf - qubes-core-agent_4.3.48-1_amd64.deb | qvm-run -p -u root --no-gui $T 'mkdir -p /root/d && cd /root/d && tar -xf - && dpkg -i qubes-core-agent_4.3.48-1_amd64.deb 2>&1 | tail -2; dpkg -l qubes-core-agent | grep ^ii | awk "{print \$2, \$3}"; sha256sum /etc/qubes/autostart/print-applet.desktop.d/30_qubes.conf'
qvm-shutdown --wait $T
check pr-cupsoff
echo; echo "######## regression: PR, cups service enabled"
qvm-service $Q cups on; check pr-cupson; qvm-service $Q cups --default
