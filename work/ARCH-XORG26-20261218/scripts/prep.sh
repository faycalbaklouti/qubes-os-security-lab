#!/bin/bash
set -euo pipefail
B=/srv/lanes/ARCH-XORG26-20261218/build
mkdir -p $B/keys $B/scripts $B/out
cd $B
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/keys/qubes-repo-archlinux-key-r4.3.asc keys/
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/keys/qubes-repo-archlinux-key-rdevel.asc keys/
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/fetch/scripts/create-archive scripts/
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/source_archlinux/scripts/generate-pkgbuild scripts/
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/conf/makepkg-x86_64.conf scripts/
scp -q -o BatchMode=yes aws:/srv/qubes-lab/repos/qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/scripts/add-qubes-repository-key scripts/
chmod +x scripts/*
[ -d src ] || git clone -q https://github.com/QubesOS/qubes-gui-agent-linux src
cd src
git fetch -q origin pull/282/head:pr282 main release4.3
echo "pr282 head: $(git rev-parse pr282)"
echo "origin/main: $(git rev-parse origin/main)"
echo "origin/release4.3: $(git rev-parse origin/release4.3)"
git merge-base --is-ancestor origin/main pr282 && echo "pr282 is on top of main"
rm -rf ../w43 ../wmain; git worktree prune
git worktree add -q --detach ../wmain pr282
git worktree add -q -b test-r43-pr282 ../w43 origin/release4.3
cd ../w43
git -c user.name="ARCH-XORG26 test build" -c user.email=test@invalid cherry-pick pr282
git log --oneline -3
git diff origin/release4.3 -- archlinux/PKGBUILD.in
cd $B
for v in w43:1.1 wmain:1; do
  wt=${v%%:*}; rel=${v##*:}
  ver=$(cat $wt/version)
  name=qubes-vm-gui-$ver-$rel
  rm -rf out/$wt; mkdir -p out/$wt
  ( cd $wt && $B/scripts/create-archive $B/$wt $B/out/$wt/$name.tar.gz )
  $B/scripts/generate-pkgbuild $wt/archlinux/PKGBUILD.in out/$wt/PKGBUILD $ver $rel
  echo "$wt: version $ver release $rel tarball $(ls out/$wt/*.tar.gz) top dir: $(tar tzf out/$wt/$name.tar.gz | head -1)"
done
cat scripts/add-qubes-repository-key
