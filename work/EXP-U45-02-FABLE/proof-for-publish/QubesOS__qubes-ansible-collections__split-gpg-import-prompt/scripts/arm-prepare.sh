set -u
. /root/proof/scripts/lib.sh
arm=$1
rpm_file=$2
fpr=$(cat /root/proof/signer.fpr)
policy=/etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
coll=/usr/share/ansible/collections/ansible_collections/qubesos/setup
echo "=== ARM $arm prepare $(ts) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "\$ sha256sum $(basename "$rpm_file")"
sha256sum "$rpm_file"
echo "\$ rpm -Uvh --oldpackage $(basename "$rpm_file")"
rpm -Uvh --oldpackage "$rpm_file" 2>&1 | tail -2
rpm -q qubes-ansible-setup
echo "\$ grep GpgImportKey $coll/playbooks/templates/split-gpg.policy.j2"
grep GpgImportKey "$coll/playbooks/templates/split-gpg.policy.j2"
echo "\$ ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal   (as user in dom0)"
(cd /home/user && runuser -u user -- ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal) < /dev/null > "/root/proof/logs/playbook-$arm.log" 2>&1
rc=$?
echo "playbook rc=$rc"
grep -A8 'PLAY RECAP' "/root/proof/logs/playbook-$arm.log"
if [ "$rc" -ne 0 ]; then
  grep -m3 -E 'ERROR|fatal' "/root/proof/logs/playbook-$arm.log"
  echo "=== ARM $arm playbook failed $(ts)"
  exit 1
fi
echo "\$ ls -l $policy && cat $policy"
ls -l "$policy"
cat "$policy"
echo "\$ qubes-policy-lint $policy"
qubes-policy-lint "$policy"
echo "lint rc=$?"
echo "== qrexec's own evaluation of the installed policy"
python3 /root/proof/scripts/evalpol.py - personal @default
python3 /root/proof/scripts/evalpol.py - work @default
python3 /root/proof/scripts/evalpol.py - work @default qubes.Gpg
python3 /root/proof/scripts/evalpol.py - personal vault-gpg
echo "== vault keyring reset: signer key removed"
inq vault-gpg "gpg --batch --yes --delete-keys $fpr 2>&1; gpg --list-keys $fpr >/dev/null 2>&1; echo \"signer key in vault: rc=\$? (2 = absent)\""
echo "== vault-side qubes.Gpg prompt pre-approved for work, as tests/verify-split-gpg.yml does"
inq_root vault-gpg 'mkdir -p /run/qubes-gpg-split && touch /run/qubes-gpg-split/stat.work && echo pre-approved'
echo "== work, before the import"
inq work 'bash -l ~/proof/verify.sh'
qvm-shutdown --wait vault-gpg < /dev/null
echo "vault state before the import: $(qvm-ls --raw-data --fields STATE vault-gpg)"
echo "=== ARM $arm prepared $(ts)"
