#!/bin/bash
# EXP-U28-ver finding 03 (QubesOS/qubes-issues#8701): an official template built for Qubes OS 4.2,
# backed up and restored on Qubes OS 4.3.2, then updated the way a user would; then the step the 4.3 upgrade guide gives.
set -u
. /root/u28v/lib.sh
T=debian-13-minimal
B=/root/u28v/bk3; mkdir -p $B
in_template() { timeout 300 qvm-run -p --no-gui -u root $T "$1" </dev/null 2>&1; }
show_repos_and_agent() {
  echo "--- Qubes OS repository lines and agent packages inside $T:"
  in_template 'grep -h -v -E "^\s*(#|$)" /etc/apt/sources.list.d/qubes-r4.list; dpkg-query -W qubes-core-agent qubes-gui-agent qubes-core-qrexec 2>/dev/null; apt-cache policy qubes-core-agent 2>/dev/null | sed -n 1,3p'
}
echo "== F03 dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-dom0-linux qubes-desktop-linux-manager qubes-dist-upgrade 2>&1
ls /etc/qubes/repo-templates/keys/

hdr "1. install an official template built for Qubes OS 4.2 (r4.2 templates-itl repository)"
timeout 900 qvm-template --releasever=4.2 info $T </dev/null 2>&1 | sed -n 1,12p
qvm-check -q $T 2>/dev/null || { timeout 3000 qvm-template --releasever=4.2 install $T </dev/null 2>&1 | tail -6; echo "[qvm-template install rc=${PIPESTATUS[0]} $(date -u +%T)]"; }
qvm-check $T 2>&1 | tail -1 || { echo "ABORT: template not installed"; exit 3; }
qvm-check -q $T || { echo "ABORT: template not installed"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 420
echo "--- features dom0 has for it:"; qvm-features $T | grep -E "^(template-|os-|qubes-)" | sed -e 's/^/    /'

hdr "2. back it up and restore it with the 4.3.2 tools (qvm-backup, qvm-backup-restore)"
printf '%s\n' 'correct horse battery staple u28v' > $B/pass
timeout 3000 qvm-backup --yes --passphrase-file $B/pass $B/ $T </dev/null 2>&1 | tail -3; echo "[qvm-backup rc=${PIPESTATUS[0]} $(date -u +%T)]"
ls -la $B/ | sed -e 's/^/    /'
qvm-remove -f $T; echo "[qvm-remove rc=$?]"; qvm-check $T 2>&1 | tail -1
echo y | timeout 3000 qvm-backup-restore --passphrase-file $B/pass $B/qubes-backup-* 2>&1 | grep -v -E "^\s*$" | tail -14; echo "[qvm-backup-restore rc=${PIPESTATUS[1]} $(date -u +%T)]"
qvm-check -q $T || { echo "ABORT: template not restored"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 420

hdr "3. the restored template, before any update"
ready $T || { echo "ABORT: $T not ready"; exit 3; }
show_repos_and_agent
qvm-shutdown --wait --timeout 180 $T

hdr "4. update it the way a 4.3 user does: qubes-vm-update --targets $T --show-output"
timeout 3000 qubes-vm-update --targets $T --show-output </dev/null > /root/u28v/out/f03-vmupdate.txt 2>&1; echo "[qubes-vm-update exit $? $(date -u +%T)]"
tail -12 /root/u28v/out/f03-vmupdate.txt | cut -c1-220
echo "--- lines of the updater output that mention a release, a repository problem or a warning:"
grep -n -i -E "warn|end.of.life|eol|r4\.2|r4\.3|obsolete|unsupported" /root/u28v/out/f03-vmupdate.txt | cut -c1-220 | head -20
echo "[$(grep -c -i -E 'warn|end.of.life|eol|obsolete|unsupported' /root/u28v/out/f03-vmupdate.txt) such warning line(s)]"
ready $T; show_repos_and_agent
echo "--- features dom0 has for it after the update:"; qvm-features $T | grep -E "^(template-|os-|qubes-|updates)" | sed -e 's/^/    /'
qvm-shutdown --wait --timeout 180 $T

hdr "5. qubes-core-agent offered for Debian 13 by the two repositories today"
timeout 200 qvm-run -p --no-gui sys-firewall 'for r in r4.2 r4.3; do printf "%s: " $r; curl -s -m 60 https://deb.qubes-os.org/$r/vm/dists/trixie/main/binary-amd64/Packages | awk "/^Package: qubes-core-agent\$/{f=1} f&&/^Version:/{print \$2; f=0}" | sort -V | tail -1; done' </dev/null 2>&1

hdr "6. the step the 4.3 upgrade guide gives for restored templates"
echo "--- [user@dom0] $ sudo qubes-dom0-update qubes-dist-upgrade"
timeout 2400 qubes-dom0-update -y qubes-dist-upgrade </dev/null 2>&1 | tail -5; rpm -q qubes-dist-upgrade
echo "--- [user@dom0] $ sudo qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade   (here with --only-update $T --assumeyes, so the lab's other templates are left alone)"
timeout 3400 qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --only-update $T --assumeyes </dev/null > /root/u28v/out/f03-distupgrade.txt 2>&1; echo "[qubes-dist-upgrade exit $? $(date -u +%T)]"
tail -25 /root/u28v/out/f03-distupgrade.txt | cut -c1-220
ready $T; show_repos_and_agent
qvm-shutdown --wait --timeout 180 $T
echo "[[F03-END $(date -u +%FT%TZ)]]"
