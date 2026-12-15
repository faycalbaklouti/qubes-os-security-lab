set -u
echo "SPLITSSH_START $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
old=$(qubes-prefs updatevm)
qubes-prefs updatevm sys-net
qubes-dom0-update -y qubes-split-ssh-dom0 < /dev/null
echo "dom0 rc=$?"
qubes-prefs updatevm "$old"
echo "updatevm restored to $(qubes-prefs updatevm)"
rpm -q qubes-split-ssh-dom0
qvm-run -p -u root fedora-44-xfce 'dnf install -y qubes-split-ssh >/dev/null 2>&1; rpm -q qubes-split-ssh qubes-gpg-split qubes-ansible-vm' < /dev/null
echo "template rc=$?"
qvm-shutdown --wait fedora-44-xfce < /dev/null
echo "SPLITSSH_END $(date -u +%FT%TZ)"
