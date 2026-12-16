set -u
cd "$W"
rm -rf qubes-builderv2 t gnupg
echo "== $(date -u +%FT%TZ) update-rpmbuildinfo with a ../ name in the buildinfo (qubes-issues#11390)"
git clone -q https://github.com/QubesOS/qubes-builderv2 && git -C qubes-builderv2 checkout -q 12fc331b832e7384ceeba902a2af6978464857cc
echo "qubes-builderv2 at $(git -C qubes-builderv2 rev-parse HEAD)"
gpg --version | head -1; sha256sum --version | head -1
export GNUPGHOME="$W/gnupg"; mkdir -m 700 "$GNUPGHOME"
gpg --batch -q --passphrase '' --quick-gen-key 'test signing key' default default never 2>/dev/null
key=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
echo "test key $key"
run(){ echo; echo "\$ $*"; eval "$@"; echo "(exit code: $?)"; }
run 'mkdir -p t/build && echo "a file outside the build directory" > t/outside.txt'
run "printf 'Format: 0.2-rpm\nChecksums-Sha256:\n 0 0 ../outside.txt\n' > t/build/x.buildinfo"
run "qubes-builderv2/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo t/build/x.buildinfo gpg \$key"
run 'sed -n "/^Signed-Checksums-Sha256:/,/^-----BEGIN PGP SIGNATURE/p" t/build/x.buildinfo'
run 'sha256sum t/outside.txt; stat -c %s t/outside.txt'
echo "== DONE"
