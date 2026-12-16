#!/bin/bash
set -eu
P=/srv/lanes/RESUBMIT-V3-gentoo/tmp/proof
G=/srv/lanes/RESUBMIT-V3-gentoo/tmp/work/qubes-gentoo
rm -rf $P/overlays $P/mirror
mkdir -p $P/overlays $P/mirror
cd $G
FIX=$(git rev-parse fix/qubes-eclass-tag-verify-and-netvm)
# overlay arms: plain exports of each tree (no .git), as Portage sees an overlay
git archive --prefix=stock/ b166e1731e5b38e12c57035559d253662f65448b | tar -x -C $P/overlays
git archive --prefix=fix/ $FIX | tar -x -C $P/overlays
git branch -f rsv3-reverted $FIX
git worktree add -q --detach $P/revert-wt rsv3-reverted
git -C $P/revert-wt -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com revert --no-edit HEAD >/dev/null
REV=$(git -C $P/revert-wt rev-parse HEAD)
git -C $P/revert-wt archive --prefix=reverted/ HEAD | tar -x -C $P/overlays
git worktree remove --force $P/revert-wt
git branch -D rsv3-reverted >/dev/null
for a in stock fix; do
  cp -a $P/overlays/$a $P/overlays/$a-live
  ln -s .qubes-gui-common.ebuild.0 $P/overlays/$a-live/app-emulation/qubes-gui-common/qubes-gui-common-9999.ebuild
done
echo "arms: stock=b166e17 fix=$FIX reverted=$REV (revert of the fix on top of it)"
cmp $P/overlays/stock/eclass/qubes.eclass $P/overlays/reverted/eclass/qubes.eclass && echo "reverted eclass == stock eclass"
diff -r -q $P/overlays/stock $P/overlays/reverted && echo "reverted tree == stock tree"
sha256sum $P/overlays/*/eclass/qubes.eclass
# mirrors
R=QubesOS_qubes-gui-common.git
git clone -q --mirror https://github.com/QubesOS/qubes-gui-common $P/mirror/genuine/$R
cd $P/mirror/genuine/$R
echo "genuine: HEAD -> $(git symbolic-ref HEAD) at $(git rev-parse HEAD)"
for t in v4.2.5 v4.2.2; do echo "genuine $t: object $(git rev-parse refs/tags/$t) type $(git cat-file -t refs/tags/$t) commit $(git rev-parse refs/tags/$t^{commit}) signed-name $(git for-each-ref --format='%(tag)' refs/tags/$t)"; done
C2=$(git rev-parse 'v4.2.2^{commit}'); C5=$(git rev-parse 'v4.2.5^{commit}')
for m in lw obj unsigned live-signed live-unsigned; do mkdir -p $P/mirror/$m; cp -a $P/mirror/genuine/$R $P/mirror/$m/$R; done
cd $P/mirror/lw/$R && git tag -f v4.2.5 $C2 >/dev/null
cd $P/mirror/obj/$R && git update-ref refs/tags/v4.2.5 refs/tags/v4.2.2
cd $P/mirror/unsigned/$R && git -c user.name=mirror -c user.email=mirror@example.invalid tag -f -a -m 'version 4.2.5' v4.2.5 $C2 >/dev/null
cd $P/mirror/live-signed/$R && git update-ref refs/heads/main $C5
cd $P/mirror/live-unsigned/$R && U=$(git -c user.name=mirror -c user.email=mirror@example.invalid commit-tree -p $C5 -m 'unsigned change on top of v4.2.5' "$C5^{tree}") && git update-ref refs/heads/main $U
for m in genuine lw obj unsigned; do cd $P/mirror/$m/$R; echo "$m: refs/tags/v4.2.5 object $(git rev-parse refs/tags/v4.2.5) type $(git cat-file -t refs/tags/v4.2.5) commit $(git rev-parse refs/tags/v4.2.5^{commit}) signed-name '$(git for-each-ref --format='%(tag)' refs/tags/v4.2.5)'"; done
for m in genuine live-signed live-unsigned; do cd $P/mirror/$m/$R; echo "$m: HEAD $(git symbolic-ref HEAD) at $(git rev-parse HEAD), tags on it: $(git tag --points-at=HEAD | tr '\n' ' ')"; done
echo "C2 (v4.2.2 commit) = $C2"; echo "C5 (v4.2.5 commit) = $C5"
du -sh $P/mirror $P/overlays
