set -u
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/src/qubes-core-qrexec
for n in 133 169 246 250 254; do
  git fetch -q origin pull/$n/head:refs/remotes/pr/$n 2>&1 | tail -1
  out=$(git merge-tree --write-tree fix/remotevm-transport-target refs/remotes/pr/$n 2>&1); rc=$?
  echo "PR #$n: merge-tree rc=$rc $(echo "$out" | head -1 | cut -c1-60) conflicts: $(echo "$out" | grep -c '^CONFLICT')"
  base=$(git merge-base origin/main refs/remotes/pr/$n); echo "   merge-base with main: $(git log -1 --format='%h %cs' $base); pr touches service= line: $(git diff $base refs/remotes/pr/$n -- qrexec/policy/parser.py | grep -c 'transport_rpc')"
done
echo "--- PR 250 parser diff (summary)"
base=$(git merge-base origin/main refs/remotes/pr/250)
git diff --stat $base refs/remotes/pr/250 | tail -n 5
git diff $base refs/remotes/pr/250 -- qrexec/policy/parser.py | grep -E '^[-+]' | grep -v -E '^(\+\+\+|---)' | cut -c1-150 | head -80
