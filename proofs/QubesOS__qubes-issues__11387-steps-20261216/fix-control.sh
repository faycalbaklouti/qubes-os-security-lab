set -x
cd qubes-core-agent-linux
git checkout -q v4.2.38
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
: moved tag, HEAD at it
git tag -f v4.2.38 'v4.2.26^{commit}'; git checkout -q v4.2.38
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
