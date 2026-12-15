set -u
echo "== $(date -u +%FT%TZ) back to the signed stock package (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
cp -a /var/lib/qubes/qubes.xml /root/prtest/qubes.xml.after-main-builds
f=/root/prtest/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
rpm -K "$f"
rpm -Uvh --oldpackage --replacepkgs "$f" 2>&1 | grep -v '^$' | tail -4
systemctl restart qubesd qubes-qmemman
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
echo "installed: $(rpm -q qubes-core-dom0); qubesd answers after ${i}s; qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman)"
echo "--- rpm -V qubes-core-dom0"; rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
echo "--- qubes.xml now against the copy taken before the main builds (diff lines)"
diff <(xmllint --format /root/prtest/qubes.xml.stock-before) <(xmllint --format /var/lib/qubes/qubes.xml) | head -40; echo "(end of diff)"
echo "--- qubesd journal since the restart: errors"; journalctl -u qubesd --since '-1min' --no-pager -o cat | grep -iE 'error|traceback|exception' | head -10; echo "(end)"
qvm-ls --raw-data --fields name,class,state --running | tr '\n' ' '; echo
echo "$(date -u +%FT%TZ) qubes-core-dom0-4.3.53-1.fc41.noarch.rpm (stock)" >> /root/prtest/SWAP.log; cat /root/prtest/SWAP.log
