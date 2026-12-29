
set -e
V=$1; BR=$2; REPO=$3; TREE=$4
cd <workdir>/trees
rm -rf $TREE; tar --no-same-owner -xf ../dl/libvirt-$V.tar.xz; mv libvirt-$V $TREE
cd $TREE
git init -q
git config user.name rpm-build; git config user.email "<rpm-build>"; git config gc.auto 0
git add --force .
git commit -q --allow-empty -a --author "rpm-build <rpm-build>" -m "libvirt-$V base"
echo "base commit $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
n=0
for p in $(grep -E '^Patch[0-9]+:' $REPO/libvirt.spec.in | awk '{print $2}'); do
  git am --reject $REPO/$p >/tmp/am.$$.log 2>&1 || { echo "FAIL applying $p"; cat /tmp/am.$$.log; exit 1; }
  n=$((n+1))
done
echo "applied $n patches; head $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree})"
git status --short | head -5
