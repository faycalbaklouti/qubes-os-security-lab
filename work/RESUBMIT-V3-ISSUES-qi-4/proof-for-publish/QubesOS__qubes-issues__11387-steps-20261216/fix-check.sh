set -x
git -C qubes-gentoo fetch -q origin pull/41/head && git -C qubes-gentoo checkout -q FETCH_HEAD && git -C qubes-gentoo rev-parse HEAD
cd qubes-core-agent-linux
: moved tag again
git tag -f v4.2.38 'v4.2.26^{commit}'
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
: genuine signed tag
git fetch -q --force origin 'refs/tags/v4.2.38:refs/tags/v4.2.38'
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
