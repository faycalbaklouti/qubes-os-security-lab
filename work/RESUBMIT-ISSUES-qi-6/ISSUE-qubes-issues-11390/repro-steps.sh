set -v
export GNUPGHOME=$(mktemp -d)
gpg --batch --passphrase '' --quick-gen-key test@example.org
t=$(mktemp -d) && mkdir "$t/build" && echo secret > "$t/outside.txt"
printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > "$t/build/x.buildinfo"
qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo "$t/build/x.buildinfo" gpg test@example.org; echo "exit $?"
grep -A1 '^Signed-Checksums' "$t/build/x.buildinfo"
