#!/bin/bash
# QubesOS/qubes-issues#8701 on a nested Qubes OS 4.3.2 lab: an official template built for Qubes OS 4.2, backed up and restored
# with the 4.3.2 tools, then updated the way a user would. Shared lab: one throwaway template; the 4.2 release key is named in a
# private copy of the template repository file (--repo-files), so dom0's own configuration stays as it is.
set -u
D=/root/completion-20261212/EXP-U28-ver; mkdir -p $D/out
T=debian-13-minimal
B=$D/bk3; mkdir -p $B
KEY=$D/RPM-GPG-KEY-qubes-4.2-primary
hdr() { echo; echo "######## $*"; }
in_template() { timeout 600 qvm-run -p --no-gui -u root $T "$1" </dev/null 2>&1; }
show_repos_and_agent() {
  qvm-start --skip-if-running $T; echo "--- inside $T (started rc=$?): active lines of qubes-r4.list, installed Qubes packages, where apt would get qubes-core-agent from"
  in_template 'grep -h -v -E "^\s*(#|$)" /etc/apt/sources.list.d/qubes-r4.list; dpkg-query -W qubes-core-agent qubes-gui-agent qubes-core-qrexec 2>/dev/null; apt-cache policy qubes-core-agent 2>/dev/null | sed -n 1,6p' | sed -e 's/^/    /'
  qvm-shutdown --wait --timeout 300 $T; echo "    [shutdown rc=$?]"
}
echo "== dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-dom0-linux qubes-desktop-linux-manager qubes-dist-upgrade 2>&1; uname -r
sha256sum $KEY
REPO=$D/qubes-templates-r4.2-key.repo
sed -e "s#^gpgkey = file:///etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-\$releasever-primary#gpgkey = file://$KEY#" /etc/qubes/repo-templates/qubes-templates.repo > $REPO
echo "--- $REPO (copy of dom0's qubes-templates.repo; only this line differs):"; diff /etc/qubes/repo-templates/qubes-templates.repo $REPO | sed -e 's/^/    /'
qvm-check -q $T 2>/dev/null && { echo "ABORT: a qube called $T already exists here"; exit 4; }

hdr "1. install an official template built for Qubes OS 4.2 (r4.2 templates-itl repository)"
timeout 900 qvm-template --repo-files $REPO --releasever=4.2 info $T </dev/null 2>&1 | sed -n 1,12p
timeout 5400 qvm-template --repo-files $REPO --releasever=4.2 install $T </dev/null > $D/out/f03-install.txt 2>&1; echo "[qvm-template install rc=$? $(date -u +%T)]"
tail -4 $D/out/f03-install.txt | cut -c1-200
qvm-check -q $T || { echo "ABORT: template not installed"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 600
echo "--- features dom0 has for it:"; qvm-features $T | grep -E "^(template-|os-|qubes-)" | sed -e 's/^/    /'

hdr "2. back it up and restore it with the 4.3.2 tools (qvm-backup, qvm-backup-restore)"
rm -f $B/qubes-2*
printf '%s\n' 'correct horse battery staple' > $B/pass
timeout 3600 qvm-backup --yes --passphrase-file $B/pass $B/ $T </dev/null > $D/out/f03-backup.txt 2>&1; echo "[qvm-backup rc=$? $(date -u +%T)]"
ls -la $B/ | grep qubes- | sed -e 's/^/    /'
qvm-remove -f $T; echo "[qvm-remove rc=$?]"; qvm-check $T 2>&1 | tail -1
echo y | timeout 3600 qvm-backup-restore --passphrase-file $B/pass $B/qubes-2* > $D/out/f03-restore.txt 2>&1; echo "[qvm-backup-restore rc=$? $(date -u +%T)]"
grep -v -E '^\s*$' $D/out/f03-restore.txt | tail -12 | cut -c1-200 | sed -e 's/^/    /'
qvm-check -q $T || { echo "ABORT: template was not restored"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 600

hdr "3. the restored template, before any update"
show_repos_and_agent

hdr "4. update it the way a 4.3 user does: qubes-vm-update --targets $T --show-output"
timeout 5400 qubes-vm-update --targets $T --show-output </dev/null > $D/out/f03-vmupdate.txt 2>&1; echo "[qubes-vm-update exit $? $(date -u +%T)]"
echo "--- repositories the update contacted:"; grep -o -E "https?://[^ ]*qubes-os\.org[^ ]*( [a-z]+)?" $D/out/f03-vmupdate.txt | sort | uniq -c | sed -e 's/^/    /' | head -8
echo "--- last lines of the updater output:"; tail -8 $D/out/f03-vmupdate.txt | cut -c1-200 | sed -e 's/^/    /'
echo "--- lines that mention a warning, end of life or an unsupported release: $(grep -c -i -E 'warn|end.of.life|eol|obsolete|unsupported' $D/out/f03-vmupdate.txt)"
grep -n -i -E 'warn|end.of.life|eol|obsolete|unsupported' $D/out/f03-vmupdate.txt | cut -c1-200 | head -10 | sed -e 's/^/    /'
qvm-shutdown --wait --timeout 300 $T 2>/dev/null
show_repos_and_agent
echo "--- features dom0 has for it after the update:"; qvm-features $T | grep -E "^(template-|os-|qubes-|updates)" | sed -e 's/^/    /'

hdr "5. qubes-core-agent offered for Debian 13 by the two repositories today"
timeout 300 qvm-run -p --no-gui sys-firewall 'for r in r4.2 r4.3; do printf "%s: " $r; curl -s -m 90 https://deb.qubes-os.org/$r/vm/dists/trixie/main/binary-amd64/Packages | awk "/^Package: qubes-core-agent\$/{f=1} f&&/^Version:/{print \$2; f=0}" | sort -V | tail -1; done' </dev/null 2>&1
echo "[[F03a-END $(date -u +%FT%TZ)]]"
