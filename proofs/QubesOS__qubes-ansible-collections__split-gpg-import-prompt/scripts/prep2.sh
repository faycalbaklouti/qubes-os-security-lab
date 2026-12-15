set -u
echo "PREP2_START $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
old=$(qubes-prefs updatevm); echo "updatevm was $old"
qubes-prefs updatevm sys-net
qubes-dom0-update -y ansible qubes-ansible < /dev/null; echo "DOM0_UPDATE_RC=$?"
qubes-prefs updatevm "$old"; echo "updatevm restored to $(qubes-prefs updatevm)"
rpm -q ansible ansible-core qubes-ansible
qvm-run -p -u root fedora-44-xfce 'rpm -q git-core gnupg2 qubes-gpg-split qubes-ansible-vm ansible-core; rpm -q git-core >/dev/null || dnf install -y git-core; rpm -q git-core' < /dev/null; echo "TPL_RC=$?"
qvm-shutdown --wait fedora-44-xfce < /dev/null
echo "PREP2_END $(date -u +%FT%TZ)"
