#!/bin/bash
# QubesOS/qubes-issues#8701 on Qubes OS 4.3.2, continued: the official R4.2 template (installed by 41-f03-oldtemplate.sh) is backed up,
# restored and updated the way a user would, then the step from the 4.3 upgrade guide is run. Lab shortcut: the template's files are
# read from dom0 with debugfs while it is halted (no boot, no mount), because every qube boot takes minutes in this nested lab.
set -u
. /root/u28v/lib.sh
T=debian-13-minimal
B=/root/u28v/bk3; mkdir -p $B
show_repos_and_agent() {
  local dev=/dev/qubes_dom0/vm-$T-root loop part
  qvm-check -q --running $T 2>/dev/null && { echo "    ($T is running, shutting it down first)"; qvm-shutdown --wait --timeout 300 $T; }
  loop=$(losetup -f --show -r -P $dev); sleep 2
  part=$(lsblk -lnpo NAME,FSTYPE $loop | awk '$2=="ext4"{print $1; exit}')
  echo "--- inside $T (read with debugfs from ${part:-?}): active lines of /etc/apt/sources.list.d/qubes-r4.list"
  debugfs -R "cat /etc/apt/sources.list.d/qubes-r4.list" $part 2>/dev/null | grep -v -E '^\s*(#|$)' | sed -e 's/^/    /'
  echo "--- inside $T: installed Qubes packages (dpkg status)"
  debugfs -R "cat /var/lib/dpkg/status" $part 2>/dev/null | awk '/^Package: (qubes-core-agent|qubes-gui-agent|qubes-core-qrexec)$/{p=$2} p&&/^Version:/{print "    " p, $2; p=""}'
  losetup -d $loop
}
echo "== F03b dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-dom0-linux qubes-dist-upgrade 2>&1
qvm-check -q $T || { echo "ABORT: $T is not installed"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 1500
echo "--- features dom0 has for the freshly installed template:"; qvm-features $T | grep -E "^(template-|os-|qubes-)" | sed -e 's/^/    /'

hdr "2. back it up and restore it with the 4.3.2 tools (qvm-backup, qvm-backup-restore)"
rm -f $B/qubes-2*
printf '%s\n' 'correct horse battery staple' > $B/pass
timeout 3600 qvm-backup --yes --passphrase-file $B/pass $B/ $T </dev/null > /root/u28v/out/f03-backup.txt 2>&1; echo "[qvm-backup rc=$? $(date -u +%T)]"
ls -la $B/ | grep qubes- | sed -e 's/^/    /'
qvm-remove -f $T; echo "[qvm-remove rc=$?]"; qvm-check $T 2>&1 | tail -1
echo y | timeout 3600 qvm-backup-restore --passphrase-file $B/pass $B/qubes-2* > /root/u28v/out/f03-restore.txt 2>&1; echo "[qvm-backup-restore rc=$? $(date -u +%T)]"
grep -v -E '^\s*$' /root/u28v/out/f03-restore.txt | tail -12 | cut -c1-200
qvm-check -q $T || { echo "ABORT: $T was not restored"; exit 3; }
qvm-prefs $T memory 1000; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 1500

hdr "3. the restored template, before any update"
show_repos_and_agent

hdr "4. update it the way a 4.3 user does: qubes-vm-update --targets $T --show-output"
timeout 5400 qubes-vm-update --targets $T --show-output </dev/null > /root/u28v/out/f03-vmupdate.txt 2>&1; echo "[qubes-vm-update exit $? $(date -u +%T)]"
echo "--- repositories the update contacted:"; grep -o -E "https?://[^ ]*qubes-os\.org[^ ]*( [a-z]+)?" /root/u28v/out/f03-vmupdate.txt | sort | uniq -c | sed -e 's/^/    /' | head -8
echo "--- last lines of the updater output:"; tail -8 /root/u28v/out/f03-vmupdate.txt | cut -c1-200 | sed -e 's/^/    /'
echo "--- lines that mention a warning, end of life or an unsupported release: $(grep -c -i -E 'warn|end.of.life|eol|obsolete|unsupported' /root/u28v/out/f03-vmupdate.txt)"
grep -n -i -E 'warn|end.of.life|eol|obsolete|unsupported' /root/u28v/out/f03-vmupdate.txt | cut -c1-200 | head -10 | sed -e 's/^/    /'
qvm-shutdown --wait --timeout 300 $T 2>/dev/null
show_repos_and_agent
echo "--- features dom0 has for it after the update:"; qvm-features $T | grep -E "^(template-|os-|qubes-|updates)" | sed -e 's/^/    /'

hdr "5. qubes-core-agent offered for Debian 13 by the two repositories today"
timeout 300 qvm-run -p --no-gui sys-firewall 'for r in r4.2 r4.3; do printf "%s: " $r; curl -s -m 90 https://deb.qubes-os.org/$r/vm/dists/trixie/main/binary-amd64/Packages | awk "/^Package: qubes-core-agent\$/{f=1} f&&/^Version:/{print \$2; f=0}" | sort -V | tail -1; done' </dev/null 2>&1

hdr "6. the step the 4.3 upgrade guide gives for restored templates"
echo "--- [user@dom0] $ sudo qubes-dom0-update qubes-dist-upgrade"
timeout 3000 qubes-dom0-update -y qubes-dist-upgrade </dev/null > /root/u28v/out/f03-dom0-install.txt 2>&1; echo "[qubes-dom0-update exit $?]"; rpm -q qubes-dist-upgrade
echo "--- [user@dom0] $ sudo qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade   (here with --only-update $T --assumeyes, so the lab's other templates are left alone)"
timeout 5400 qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --only-update $T --assumeyes </dev/null > /root/u28v/out/f03-distupgrade.txt 2>&1; echo "[qubes-dist-upgrade exit $? $(date -u +%T)]"
tail -15 /root/u28v/out/f03-distupgrade.txt | cut -c1-200 | sed -e 's/^/    /'
qvm-shutdown --wait --timeout 300 $T 2>/dev/null
show_repos_and_agent
echo "[[F03b-END $(date -u +%FT%TZ)]]"
