set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
echo "### run-tests"; git show origin/main:run-tests
echo "### .gitlab-ci.yml"; git show origin/main:.gitlab-ci.yml | head -90
echo "### ci dir"; git ls-tree --name-only origin/main ci/ 2>/dev/null
echo "### gen_req and fixture bits"
sed -n '37,60p;130,200p;201,243p' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py
grep -n -A12 'def gen_req' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py | head -40
sed -n '2100,2135p' /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/tests-parser-main.py
