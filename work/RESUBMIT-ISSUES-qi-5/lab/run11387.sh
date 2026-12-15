#!/bin/bash
W=/tmp/qi5-run/11387
rm -rf "$W"; mkdir -p "$W"; cd "$W" || exit 1
run() { echo; echo "\$ $*"; eval "$@"; }
check='die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
{
echo "== $(date -u +%FT%TZ) qubes.eclass tag check (qubes-issues#11387)"
echo "$(. /etc/os-release; echo "$PRETTY_NAME"), $(git --version), $(gpg --version | head -1)"
echo
echo "######## steps as written in the issue"
run "git clone -q https://github.com/QubesOS/qubes-core-agent-linux"
run "git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo"
run "git -C qubes-gentoo rev-parse HEAD"
run "cd qubes-core-agent-linux"
run "git tag -f v4.2.38 'v4.2.26^{commit}'"
run "GNUPGHOME=\$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c '$check'"
echo
echo "######## what the tag is now"
run "git cat-file -t v4.2.38; git rev-parse 'v4.2.38^{commit}' 'v4.2.26^{commit}'; git tag --points-at=v4.2.38"
echo
echo "######## control: the genuine signed v4.2.38 tag, stock eclass"
run "git fetch -q --force origin 'refs/tags/v4.2.38:refs/tags/v4.2.38'"
run "git cat-file -t v4.2.38"
run "GNUPGHOME=\$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c '$check'"
echo
echo "######## the same two checks with the eclass of QubesOS/qubes-gentoo#41"
run "git -C ../qubes-gentoo fetch -q origin pull/41/head"
run "git -C ../qubes-gentoo worktree add -q ../qubes-gentoo-pr41 FETCH_HEAD"
run "git -C ../qubes-gentoo-pr41 rev-parse HEAD"
run "git checkout -q v4.2.38"
run "GNUPGHOME=\$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo-pr41 T=\$(mktemp -d) bash -c '$check'"
run "git tag -f v4.2.38 'v4.2.26^{commit}'"
run "git checkout -q v4.2.38"
run "GNUPGHOME=\$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo-pr41 T=\$(mktemp -d) bash -c '$check'"
echo
echo "== $(date -u +%FT%TZ) DONE"
} > "$W/run11387.log" 2>&1
