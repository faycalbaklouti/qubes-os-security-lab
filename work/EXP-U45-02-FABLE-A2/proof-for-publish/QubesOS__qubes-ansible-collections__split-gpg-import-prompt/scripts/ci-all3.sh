set -u
cd /root/proof/logs
for f in ci-patched.log ci-patched-test.log ci-patched-cleanup.log; do [ -e "$f" ] && mv "$f" "full-try2-$f"; done
old=$(qubes-prefs updatevm)
qubes-prefs updatevm sys-net
echo "CI3_START updatevm=$(qubes-prefs updatevm) $(date -u +%FT%TZ)" >> ci-progress.log
rm -f /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy /etc/qubes/policy.d/30-split-ssh-ci-vault-ssh.policy
bash /root/proof/scripts/ci-arm.sh main /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm full > ci-main.log 2>&1
echo "CI3_MAIN_END $(date -u +%FT%TZ)" >> ci-progress.log
rm -f /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy /etc/qubes/policy.d/30-split-ssh-ci-vault-ssh.policy
bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full > ci-patched.log 2>&1
qubes-prefs updatevm "$old"
echo "CI3_ALL_END $(date -u +%FT%TZ) updatevm restored to $(qubes-prefs updatevm)" >> ci-progress.log
