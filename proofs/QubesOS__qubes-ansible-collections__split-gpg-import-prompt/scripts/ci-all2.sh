set -u
cd /root/proof/logs
for f in ci-patched.log ci-patched-test.log ci-patched-cleanup.log; do mv "$f" "full-try1-$f"; done
old=$(qubes-prefs updatevm); echo "UPDATEVM_WAS $old $(date -u +%FT%TZ)" >> ci-progress.log
bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm reduced > ci-patched.log 2>&1
for f in ci-patched.log ci-patched-test.log ci-patched-cleanup.log; do mv "$f" "gpg-$f"; done
echo "CI_PATCHED_GPG_END $(date -u +%FT%TZ)" >> ci-progress.log
qubes-prefs updatevm sys-net
echo "updatevm for the full run: $(qubes-prefs updatevm)" > ci-patched-updatevm.txt
bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full > ci-patched.log 2>&1
qubes-prefs updatevm "$old"
echo "updatevm restored to $(qubes-prefs updatevm)" >> ci-patched-updatevm.txt
echo "CI2_ALL_END $(date -u +%FT%TZ)" >> ci-progress.log
