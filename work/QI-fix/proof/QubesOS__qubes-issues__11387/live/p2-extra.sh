#!/bin/bash
# Extra "after" variants on top of the PR template, to find out what the PR still misses:
#   e2e-qig-tpl-ct   = PR + net-firewall/conntrack-tools
#   e2e-qig-tpl-full = PR + net-firewall/conntrack-tools + dev-python/python-daemon
set -u
L=/root/e2e/QI-fix
echo "== boot_id $(cat /proc/sys/kernel/random/boot_id); $(date -u)"
sha256sum $L/extra-binpkgs.tar.gz
for v in ct full; do
  T=e2e-qig-tpl-$v
  qvm-check -q $T 2>/dev/null || qvm-clone -q e2e-qig-tpl-pr $T
  qvm-prefs -s $T memory 800; qvm-prefs -s $T maxmem 0; qvm-prefs -s $T netvm ''
  qvm-start -q $T || { echo "ABORT $T"; exit 1; }
  R() { qvm-run -q -u root --pass-io --no-gui $T "$1" 2>&1; }
  R "cat > /root/extra.tar.gz" < $L/extra-binpkgs.tar.gz
  if [ $v = ct ]; then pk="net-firewall/conntrack-tools"; else pk="net-firewall/conntrack-tools dev-python/python-daemon"; fi
  echo "+ [$T] emerge --oneshot --usepkgonly $pk"
  R "tar xzf /root/extra.tar.gz -C / && emerge --oneshot --usepkgonly --color=n $pk > /root/emerge-extra.log 2>&1; echo emerge-exit=\$?; grep -E '>>> Completed' /root/emerge-extra.log; command -v conntrack; python3 -c 'import daemon; print(\"python-daemon\", daemon.__file__)' 2>&1 | tail -1"
  qvm-shutdown -q --wait $T
done
echo EXTRA-DONE
