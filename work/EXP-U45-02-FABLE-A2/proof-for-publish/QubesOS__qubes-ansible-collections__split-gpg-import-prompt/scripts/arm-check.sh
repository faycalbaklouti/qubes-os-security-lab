set -u
. /root/proof/scripts/lib.sh
arm=$1
mark=$2
fpr=$(cat /root/proof/signer.fpr)
echo "=== ARM $arm check $(ts)"
echo "== dom0 log lines for qubes.GpgImportKey since $mark"
journalctl --since "$mark" --no-pager -o short-iso | grep -E 'GpgImportKey'
echo "== vault keyring"
inq vault-gpg "gpg --with-colons --list-keys $fpr 2>/dev/null | grep -E '^(pub|uid)'; gpg --list-keys $fpr >/dev/null 2>&1; echo \"signer key in vault: rc=\$? (0 = present, 2 = absent)\""
inq_root vault-gpg 'mkdir -p /run/qubes-gpg-split && touch /run/qubes-gpg-split/stat.work && echo pre-approved'
echo "== work, after the import"
inq work 'bash -l ~/proof/verify.sh'
echo "=== ARM $arm checked $(ts)"
