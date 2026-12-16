set -x
git clone -q https://github.com/QubesOS/qubes-core-agent-linux
git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo
git -C qubes-gentoo rev-parse HEAD
cd qubes-core-agent-linux
git tag -f v4.2.38 'v4.2.26^{commit}'
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
git cat-file -t v4.2.38; git rev-parse 'v4.2.38^{commit}' 'v4.2.26^{commit}'; git tag --points-at=v4.2.38
: control, the genuine signed tag
git fetch -q --force origin 'refs/tags/v4.2.38:refs/tags/v4.2.38'
git cat-file -t v4.2.38
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
