#!/bin/bash
set -u
S=/srv/lanes/RESUBMIT-V3-gentoo/tmp/issue-repro
rm -rf $S && mkdir -p $S && cd $S
git clone -q https://github.com/QubesOS/qubes-core-agent-linux
for arm in stock fix; do
  rm -rf ov-$arm && mkdir ov-$arm
  if [ $arm = stock ]; then rev=b166e1731e5b38e12c57035559d253662f65448b; else rev=10ff3f441070f548e0e4612ec933c26b2c9558c0; fi
  git -C /srv/lanes/RESUBMIT-V3-gentoo/tmp/work/qubes-gentoo archive $rev | tar -x -C ov-$arm
done
check() {  # check <arm> <label>
  out=$(cd $S/qubes-core-agent-linux && GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=$S/ov-$1 bash -c 'die() { echo "die: $*" >&2; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38 >/dev/null; echo rc=$?' 2>&1 | grep -E '^(die|rc)' | tr '\n' ' ')
  echo "  $1: $out"
}
cd $S/qubes-core-agent-linux
echo "HEAD after clone: $(git rev-parse --short HEAD) ($(git describe --tags --always HEAD))"
echo "== issue steps as queued: genuine v4.2.38, nothing checked out"; check stock; check fix
git tag -f v4.2.38 'v4.2.26^{commit}' >/dev/null
echo "== issue steps as queued: v4.2.38 moved to the v4.2.26 commit, nothing checked out"; check stock; check fix
git checkout -q v4.2.38
echo "== moved v4.2.38 checked out (HEAD $(git rev-parse --short HEAD)), as git-r3 would"; check stock; check fix
git tag -d v4.2.38 >/dev/null && git fetch -q --force origin tag v4.2.38 && git checkout -q v4.2.38
echo "== genuine v4.2.38 checked out (HEAD $(git rev-parse --short HEAD), $(git cat-file -t refs/tags/v4.2.38) $(git for-each-ref --format='%(tag)' refs/tags/v4.2.38))"; check stock; check fix
