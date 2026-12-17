D=/srv/qubes-lab/runs/completion-20261212/COVERAGE-A1-UNLISTED-20261217; mkdir -p $D/scratch; cd $D/scratch
[ -d tw.git ] || git clone -q --bare https://github.com/QubesOS/qubes-template-whonix.git tw.git
cd tw.git
for b in devel-r40 fixes+speedup in-vm-kernel; do
 echo "== $b"; git log -1 --format="%h %ad %an %s" --date=short $b
 base=$(git merge-base $b master); echo "merge-base with QubesOS master: $(git log -1 --format='%h %ad' --date=short $base)"
 git log --format="  %h %ad %an %s" --date=short $base..$b | head -8
 git diff --stat $base $b | tail -3
done
echo "== audited heads present in mirror?"; for s in 8f1826200a56 d2d20ca6afae; do git cat-file -t $s 2>&1; done
cd /srv/qubes-lab/repos
echo "== builder v1 refs"; grep -rn -i "template-whonix\|template-kicksecure" qubes-builder/example-configs qubes-builder/Makefile* 2>/dev/null | head -10
echo "== other repos referencing QubesOS mirror URL"; grep -rln "QubesOS/qubes-template-whonix\|QubesOS/qubes-template-kicksecure" --include=*.yml --include=*.conf --include=*.py --include=*.sh --include=*.mk . 2>/dev/null | head
