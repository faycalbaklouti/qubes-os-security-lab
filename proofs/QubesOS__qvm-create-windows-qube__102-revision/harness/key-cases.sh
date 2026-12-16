#!/bin/bash
# key-cases.sh <mirrors dir>: install.sh's new check against two tips signed by a throwaway key
#   foreign-key: one commit on top of the genuine history, signed by a key that is not in maintainers.asc
#   key-added:   then one more commit that appends that key to maintainers.asc, signed with it (the limit of the fix)
set -u
m=$1; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export GNUPGHOME=$t/signer; mkdir -m 700 "$GNUPGHOME"
gpg -q --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Throwaway test key <test@example.invalid>' ed25519 sign 1d
fpr=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
echo "throwaway key: $fpr"
git clone -q "file://$m/genuine.git" "$t/repo" && cd "$t/repo" || exit 1
git config user.name test; git config user.email test@example.invalid; git config user.signingkey "$fpr"
sed -i '2i # TEST-TAMPERED: this line was added by a commit signed with a key outside maintainers.asc' qvm-create-windows-qube
git commit -q -S -am 'test: commit signed by a key outside maintainers.asc'
git clone -q --bare . "$t/foreign-key.git"
gpg --armor --export "$fpr" >> maintainers.asc
git commit -q -S -am 'test: add the signing key to maintainers.asc'
git clone -q --bare . "$t/key-added.git"
for c in foreign-key key-added; do
  export GNUPGHOME=$(mktemp -d -p "$t")
  git clone -q "file://$t/$c.git" "$t/check-$c"
  cmd='gpg --import maintainers.asc && git verify-commit HEAD'
  echo "=== new check, $c tip $(git -C "$t/check-$c" rev-parse --short HEAD) on top of 3da35c5"
  echo "$ $cmd"
  (cd "$t/check-$c" && bash -c "$cmd" 2>&1 | grep -E 'using|Good signature|Can.t check|No public key|BAD'; echo "exit code: ${PIPESTATUS[0]}")
done
