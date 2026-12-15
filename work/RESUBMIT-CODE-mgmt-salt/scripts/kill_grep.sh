#!/bin/sh
R=/srv/qubes-lab/repos/qubes-core-admin
for b in origin/main origin/release4.3 v4.3.53; do
echo "######## $b"
git -C $R show $b:qubes/vm/qubesvm.py | awk '/    async def kill\(self\)/{p=1} p{print NR": "$0} /^    (async )?def / && p && !/async def kill/{exit}' | head -60
git -C $R show $b:qubes/vm/qubesvm.py | grep -n -E 'cancel_start|_start_task|startup_lock' | head -20
done
echo "######## 4.3.53 dispvm start/cleanup"
git -C $R show v4.3.53:qubes/vm/dispvm.py | sed -n '/    async def cleanup(self/,/    def create_qdb_entries/p'
echo "######## connection_lost in api/__init__.py (main)"
git -C $R show origin/main:qubes/api/__init__.py | grep -n -B2 -A12 'def connection_lost' | head -40
git -C $R show origin/main:qubes/api/__init__.py | grep -n -B3 -A14 'def cancel' | head -50
echo "######## tags"
git -C $R tag --contains 4a97c1bf 2>/dev/null | grep -E '^v4' | head -5
git -C $R log --oneline -3 v4.3.53 | cat
git -C $R log -1 --format='%cI' v4.3.53; git -C $R log -1 --format='%cI' v4.3.55
