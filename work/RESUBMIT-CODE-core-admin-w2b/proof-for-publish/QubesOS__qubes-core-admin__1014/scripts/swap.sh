set -u
f=/root/prtest/rpms/${RPM:?file name of the qubes-core-dom0 build to install}
echo "== $(date -u +%FT%TZ) swap to $RPM (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id))"
sha256sum "$f"
rpm -Uvh --oldpackage --replacepkgs "$f" 2>&1 | grep -v '^$' | tail -4
systemctl restart qubesd qubes-qmemman
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
echo "installed: $(rpm -q qubes-core-dom0); qubesd answers after ${i}s; qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman)"
(cd /usr/lib/python3.13/site-packages/qubes && sha256sum api/admin.py ext/gui.py ext/audio.py)
echo "$(date -u +%FT%TZ) $RPM" >> /root/prtest/SWAP.log
