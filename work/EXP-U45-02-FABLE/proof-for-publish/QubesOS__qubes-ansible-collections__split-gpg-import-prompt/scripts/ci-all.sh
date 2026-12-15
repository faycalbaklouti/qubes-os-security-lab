set -u
for q in work personal vault-gpg; do qvm-shutdown --wait "$q" < /dev/null 2>&1 | tail -1; done
bash /root/proof/scripts/install-splitssh.sh > /root/proof/logs/install-splitssh.log 2>&1
echo "INSTALL_SPLITSSH_END $(date -u +%FT%TZ)" >> /root/proof/logs/ci-progress.log
bash /root/proof/scripts/ci-arm.sh base /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm reduced > /root/proof/logs/ci-base.log 2>&1
echo "CI_BASE_END $(date -u +%FT%TZ)" >> /root/proof/logs/ci-progress.log
bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full > /root/proof/logs/ci-patched.log 2>&1
echo "CI_ALL_END $(date -u +%FT%TZ)" >> /root/proof/logs/ci-progress.log
