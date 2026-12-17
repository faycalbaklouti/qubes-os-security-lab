
set -u
cd /srv/qubes-lab/repos/qubes-core-admin
git show origin/main:qubes/vm/qubesvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/qubesvm_main.py
git show origin/main:qubes/vm/mix/dvmtemplate.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dvmtemplate_main.py
git show origin/main:qubes/tests/integ/dispvm.py > /srv/qubes-lab/runs/completion-20261212/OPENQA-UPDATE-20261217/src/dispvm_integ_main.py
echo "=== main merge of 4a97c1bf"
git log --merges --ancestry-path --format='%h %ad %s' --date=iso 4a97c1bf..origin/main | tail -3
echo "=== main history of dispvm.py / dvmtemplate.py since 2026-07-01"
git log --since=2026-07-01 --format='%h %ad %an | %s' --date=short origin/main -- qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py | head -50
echo "=== release4.3 history of dispvm.py / dvmtemplate.py since 2026-07-01"
git log --since=2026-07-01 --format='%h %ad %an | %s' --date=short v4.3.55 -- qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py | head -50
