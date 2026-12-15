set -u
. /root/proof/scripts/lib.sh
fpr=$(cat /root/proof/signer.fpr)
policy=/etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
echo "=== without the collection's policy $(ts) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "\$ rm $policy"
rm -f "$policy"
echo "\$ grep -rl GpgImportKey /etc/qubes/policy.d/ /etc/qubes-rpc/policy/"
grep -rl GpgImportKey /etc/qubes/policy.d/ /etc/qubes-rpc/policy/
echo "grep rc=$? (1 = no policy file mentions the service)"
echo "== qrexec's own evaluation of the installed policy"
python3 /root/proof/scripts/evalpol.py - personal @default
echo "== vault keyring reset: signer key removed"
inq vault-gpg "gpg --batch --yes --delete-keys $fpr 2>&1; gpg --list-keys $fpr >/dev/null 2>&1; echo \"signer key in vault: rc=\$? (2 = absent)\""
mark=$(date '+%Y-%m-%d %H:%M:%S')
echo "== personal: the documented import command in a login shell"
timeout 300 qvm-run -p personal 'bash -l ~/proof/import.sh' < /dev/null
echo "qvm-run rc=$?"
echo "== dom0 log lines for qubes.GpgImportKey since $mark"
journalctl --since "$mark" --no-pager -o short-iso | grep -E 'GpgImportKey'
echo "== vault keyring"
inq vault-gpg "gpg --list-keys $fpr >/dev/null 2>&1; echo \"signer key in vault: rc=\$? (0 = present, 2 = absent)\""
echo "=== done $(ts)"
