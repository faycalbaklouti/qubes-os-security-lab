set -eu
mkdir -p ~/proof
cd ~/proof
export GNUPGHOME=$HOME/proof/signer-gnupg
rm -rf "$GNUPGHOME" demo demo.bundle
mkdir -m 700 "$GNUPGHOME"
gpg --batch --passphrase '' --quick-gen-key 'Release Signer <release@example.org>' ed25519 sign never 2>&1
fpr=$(gpg --with-colons --list-keys release@example.org | awk -F: '/^fpr:/ {print $10; exit}')
echo "$fpr" > signer.fpr
echo "SIGNER_FPR=$fpr"
gpg --armor --export "$fpr" > signer.asc
printf 'release 1.0\n' > release.txt
gpg --batch --yes --local-user "$fpr" --armor --detach-sign -o release.txt.asc release.txt
git init -q demo
git -C demo -c user.name='Release Signer' -c user.email=release@example.org -c gpg.program=gpg -c user.signingkey="$fpr" commit -q -S --allow-empty -m 'Release 1.0'
git -C demo log -1 --format='signed commit %H (%G? in the signing qube)'
git -C demo bundle create ../demo.bundle --all 2>&1
ls -l signer.asc release.txt release.txt.asc demo.bundle
