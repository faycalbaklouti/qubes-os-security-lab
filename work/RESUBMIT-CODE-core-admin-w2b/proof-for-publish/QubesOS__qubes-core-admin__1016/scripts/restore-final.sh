set -u
echo "== $(date -u +%FT%TZ) final state check (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
f=/root/prtest/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
if [ "$(rpm -q qubes-core-dom0)" != "qubes-core-dom0-4.3.53-1.fc41.noarch" ]; then
  rpm -K "$f"
  rpm -Uvh --oldpackage --replacepkgs "$f" 2>&1 | grep -v '^$' | tail -4
  systemctl restart qubesd qubes-qmemman
  for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
fi
echo "installed: $(rpm -q qubes-core-dom0); qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman)"
rpm -qi qubes-core-dom0 | grep -E '^Signature'
echo "--- rpm -V qubes-core-dom0"; rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
sha256sum /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
echo "clockvm=[$(qubes-prefs clockvm)] default_guivm=[$(qubes-prefs default_guivm)]"
echo "test qubes left: [$(qvm-ls --raw-list | grep -E '^(test-|disp[0-9])' | tr '\n' ' ')]"
echo "policy files: $(ls /etc/qubes/policy.d | tr '\n' ' ')"
echo "--- qubes.xml now against the copy taken before the tests (diff lines)"
diff <(xmllint --format /root/prtest/qubes.xml.before) <(xmllint --format /var/lib/qubes/qubes.xml) | head -30; echo "(end of diff)"
cat /root/prtest/SWAP.log
