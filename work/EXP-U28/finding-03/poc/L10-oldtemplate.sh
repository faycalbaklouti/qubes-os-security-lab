
exec > >(tee logs/L10-oldtemplate.log) 2>&1
echo "== L10 #8701: template from the previous release on 4.3.2 $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-admin-client qubes-dist-upgrade 2>&1; ls /etc/qubes/repo-templates/keys/ 2>&1 | tr '\n' ' '; echo
timeout 600 qvm-template --releasever=4.2 list --available 2>&1 | grep -E "minimal|^Available" | head -12
T=debian-12-minimal
qvm-check -q $T 2>/dev/null || timeout 1800 qvm-template --releasever=4.2 install --yes $T 2>&1 | tail -6
qvm-check $T || { echo "TEMPLATE NOT INSTALLED"; exit 0; }
qvm-features $T | grep -E "^(os-version|os-distribution|template-buildtime|qrexec)" ; qvm-prefs $T maxmem 0; qvm-prefs $T memory 800; qvm-prefs $T qrexec_timeout 600
ready $T
echo "-- repositories inside the template (what a restored 4.2 template carries):"
qvm-run -p -u root $T 'grep -h -v "^#" /etc/apt/sources.list.d/qubes*.list 2>/dev/null; dpkg-query -W qubes-core-agent qubes-gui-agent 2>/dev/null' < /dev/null
qvm-shutdown --wait $T
echo "-- the updater, as a user would run it (qubes-vm-update --targets $T):"
QTMO=1500 timeout 1500 qubes-vm-update --targets $T --show-output 2>&1 | tail -25; echo "[qubes-vm-update exit ${PIPESTATUS[0]}]"
ready $T
echo "-- after the update:"
qvm-run -p -u root $T 'grep -h -v "^#" /etc/apt/sources.list.d/qubes*.list 2>/dev/null; dpkg-query -W qubes-core-agent qubes-gui-agent 2>/dev/null' < /dev/null
qvm-shutdown --wait $T
qvm-remove -f $T; qvm-check $T 2>&1 | tail -1
