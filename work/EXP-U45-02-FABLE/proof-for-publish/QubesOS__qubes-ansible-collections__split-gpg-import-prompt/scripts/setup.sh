set -u
. /root/proof/scripts/lib.sh
echo "SETUP_START $(ts) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "== versions"
cat /etc/qubes-release
rpm -q xen qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 qubes-gpg-split-dom0 qubes-ansible ansible ansible-core
echo "== shipped policy files that mention qubes.GpgImportKey"
grep -rn GpgImportKey /etc/qubes/policy.d/ /etc/qubes-rpc/policy/; echo "grep rc=$?"
echo "== create the vault"
qvm-check -q vault-gpg 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label black --property netvm='' vault-gpg < /dev/null
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,NETVM,LABEL vault-gpg work personal
echo "== shipped policy, before the playbook"
python3 /root/proof/scripts/evalpol.py - personal @default
python3 /root/proof/scripts/evalpol.py - personal vault-gpg
echo "== client config: per-qube domain file and template profile"
for q in work personal; do echo "-- $q"; inq $q 'ls -l /rw/config/gpg-split-domain 2>&1; grep -n QUBES_GPG_DOMAIN= /etc/profile.d/qubes-gpg.sh; rpm -q qubes-gpg-split gnupg2 git-core'; done
echo "== signer key and signed data in personal (the qube playing the compromised client)"
qvm-run -p personal 'bash -s' < /root/proof/scripts/personal-setup.sh
inq personal 'cat ~/proof/signer.fpr' > /root/proof/signer.fpr
echo "signer fingerprint: $(cat /root/proof/signer.fpr)"
for f in import.sh import-wrapper.sh; do put personal $f /root/proof/scripts/$f; done
echo "== signed data delivered to work"
for f in release.txt release.txt.asc demo.bundle; do inq personal "cat ~/proof/$f" | qvm-run -p work "mkdir -p ~/proof && cat > ~/proof/$f"; done
for f in verify.sh normal-use.sh; do put work $f /root/proof/scripts/$f; done
inq work 'cd ~/proof && rm -rf demo && git clone -q demo.bundle demo && git -C demo config gpg.program qubes-gpg-client-wrapper && git -C demo log -1 --format="cloned %H %s" && ls -l'
echo "== vault owner key (for the normal-use checks)"
inq vault-gpg "gpg --list-keys owner@example.org >/dev/null 2>&1 || gpg --batch --passphrase '' --quick-gen-key 'Vault Owner <owner@example.org>' ed25519 sign never 2>&1; gpg --list-keys owner@example.org"
echo "SETUP_END $(ts)"
