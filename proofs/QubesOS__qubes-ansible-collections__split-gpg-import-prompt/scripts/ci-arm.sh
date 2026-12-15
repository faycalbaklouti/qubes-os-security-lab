set -u
arm=$1
rpm_file=$2
mode=$3
dir=/home/user/ci/ci-$arm
vars="-e test_template=fedora-44-xfce -e test_prefix=ci"
echo "=== CI $arm ($mode) start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -Uvh --oldpackage "$rpm_file" 2>&1 | tail -1
rpm -q qubes-ansible-setup
cd "$dir" || exit 1
echo "checkout: $dir, $(cat "$dir.id")"
echo "\$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2"
grep GpgImportKey playbooks/templates/split-gpg.policy.j2
if [ "$mode" = full ]; then
  set -- tests/test.yml
else
  set -- tests/setup.yml tests/cleanup-mgmt-dispvms.yml playbooks/split_gpg.yml tests/verify-split-gpg.yml
  vars="$vars -e vault=ci-vault-gpg -e clients=ci-work"
fi
echo "\$ sudo ansible-playbook -vvvv $* $vars"
runuser -u user -- sudo ansible-playbook -vvvv "$@" $vars < /dev/null > "/root/proof/logs/ci-$arm-test.log" 2>&1
echo "test rc=$?"
echo "\$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci"
runuser -u user -- sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci < /dev/null > "/root/proof/logs/ci-$arm-cleanup.log" 2>&1
echo "cleanup rc=$?"
grep -A12 'PLAY RECAP' "/root/proof/logs/ci-$arm-test.log" | tail -13
grep -A12 'PLAY RECAP' "/root/proof/logs/ci-$arm-cleanup.log" | tail -13
qvm-ls --raw-data --fields NAME | grep '^ci-' || echo "no ci-* qubes left"
ls /etc/qubes/policy.d/ | grep -i -E 'ci-' || echo "no ci-* policy files left"
echo "=== CI $arm end $(date -u +%FT%TZ)"
