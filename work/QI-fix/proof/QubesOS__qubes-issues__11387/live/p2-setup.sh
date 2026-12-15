#!/bin/bash
# Bare-metal Qubes OS 4.3.2: install the official gentoo-minimal template (as shipped), then make the
# "after" template: a clone with qubes-gentoo PR #41 applied via Gentoo binary packages built from the
# PR's ebuild/eclass (emerge --usepkgonly inside the clone, the way a template update installs).
set -u
L=/root/e2e/QI-fix; T=e2e-qig-tpl-pr
echo "== boot_id $(cat /proc/sys/kernel/random/boot_id); $(cat /etc/qubes-release); xen $(xl info xen_version); $(date -u)"
echo "+ sha256sum gentoo-minimal.rpm pr-binpkgs.tar.gz"; sha256sum $L/gentoo-minimal.rpm $L/pr-binpkgs.tar.gz
if ! qvm-check -q gentoo-minimal 2>/dev/null; then
  exec 8>/root/e2e/LOCK; echo "+ flock /root/e2e/LOCK ($(date -u +%T))"; flock -w 5400 8 || { echo ABORT-lock; exit 1; }
  echo "+ qvm-template install --nogpgcheck gentoo-minimal.rpm   (RPM signature checked separately: Qubes 4.2 community templates key, OK)"
  qvm-template install --nogpgcheck --yes $L/gentoo-minimal.rpm 2>&1 | tail -4
  flock -u 8; echo "+ lock released ($(date -u +%T))"
fi
qvm-features gentoo-minimal qrexec >/dev/null 2>&1 || qvm-features gentoo-minimal qrexec 1
qvm-features gentoo-minimal os >/dev/null 2>&1 || qvm-features gentoo-minimal os Linux
echo "+ qvm-features gentoo-minimal"; qvm-features gentoo-minimal | grep -E "qrexec|os|template-(name|version|release|buildtime)"
qvm-check -q $T 2>/dev/null || qvm-clone gentoo-minimal $T
qvm-prefs -s $T memory 800; qvm-prefs -s $T maxmem 0; qvm-prefs -s $T netvm ''; qvm-prefs -s $T qrexec_timeout 300
qvm-start -q $T || { echo "ABORT: $T did not start"; exit 1; }
R() { qvm-run -q -u root --pass-io --no-gui $T "$1" 2>&1; }
echo "+ [tpl] before: USE, nft, firewall units"; R "cat /var/db/pkg/app-emulation/qubes-core-agent-linux-*/USE; command -v nft || echo 'nft: not installed'; ls /lib/systemd/system/qubes-firewall.service /etc/xen/scripts/vif-route-qubes 2>&1"
R "cat > /root/pr-binpkgs.tar.gz" < $L/pr-binpkgs.tar.gz
echo "+ [tpl] tar xzf pr-binpkgs.tar.gz -C /"; R "sha256sum /root/pr-binpkgs.tar.gz; tar xzf /root/pr-binpkgs.tar.gz -C / && sha256sum /var/db/repos/qubes/app-emulation/qubes-core-agent-linux/qubes-core-agent-linux-4.2.26.ebuild /var/db/repos/qubes/eclass/qubes.eclass"
echo "+ [tpl] emerge --oneshot --usepkgonly =app-emulation/qubes-core-agent-linux-4.2.26"
R "emerge --oneshot --usepkgonly --color=n =app-emulation/qubes-core-agent-linux-4.2.26 > /root/emerge-k.log 2>&1; echo emerge-exit=\$?; grep -E '>>> (Emerging|Installing|Completed)|ERROR|systemctl|Created symlink' /root/emerge-k.log | tail -20"
R "cat /root/emerge-k.log" > $L/emerge-usepkgonly.log
echo "+ [tpl] after: nft, units, enabled state"; R "command -v nft; nft --version; ls /lib/systemd/system/qubes-firewall.service /lib/systemd/system/qubes-iptables.service /lib/systemd/system/qubes-antispoof.service /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-antispoof.nft /etc/xen/scripts/vif-route-qubes 2>&1; systemctl is-enabled qubes-network qubes-firewall qubes-iptables qubes-antispoof 2>&1 | paste -sd' '"
qvm-shutdown -q --wait $T
echo "SETUP-DONE $(date -u +%T)"
