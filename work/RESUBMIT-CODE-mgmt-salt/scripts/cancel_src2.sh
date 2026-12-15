cd /srv/qubes-lab/repos/qubes-core-admin || exit 0
git log -1 --format='main %H %ad' --date=short origin/main
git show origin/main:qubes/vm/qubesvm.py | awk '/    async def cancel_start\(self/,/    async def kill\(self\)/' | head -60
echo "---- 9bb1f6d8"
git show --stat --format='%h %an %ad%n%s%n%n%b' --date=short 9bb1f6d8 | head -40
echo "---- branches containing it"
git branch -r --contains 9bb1f6d8 | head
echo "---- release4.3 head and tags"
git log -1 --format='%h %ad %s' --date=short origin/release4.3
git tag --points-at origin/release4.3
