cd /srv/qubes-lab/repos/qubes-core-admin 2>/dev/null || { echo NO_REPO; exit 0; }
git log -1 --format='%H %ad' --date=short origin/release4.3 2>/dev/null
git tag --contains origin/release4.3 2>/dev/null | head -3
git describe --tags origin/release4.3 2>/dev/null
for ref in v4.3.53 origin/release4.3 origin/main; do
  echo "################ $ref"
  git show $ref:qubes/vm/qubesvm.py 2>/dev/null | awk '/    async def kill\(self\)/,/    async def suspend/' | head -60
done
echo "################ v4.3.53 dispvm start()"
git show v4.3.53:qubes/vm/dispvm.py | awk '/    async def start\(self, \*\*kwargs\)/,/    def create_qdb_entries/' | head -40
echo "################ v4.3.53 dispvm cleanup()/_delete_domain/on_domain_shutdown"
git show v4.3.53:qubes/vm/dispvm.py | grep -n 'auto_cleanup\|_delete_domain\|def cleanup\|domain-shutdown\|domain-start-failed' | head -40
