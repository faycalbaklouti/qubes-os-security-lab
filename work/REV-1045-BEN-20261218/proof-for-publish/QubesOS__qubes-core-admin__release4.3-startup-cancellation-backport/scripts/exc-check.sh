set -u
cd /work/core-admin
git config --global --add safe.directory '*'
for ref in origin/release4.3 r43-cancel-start-backport origin/main; do
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $ref
  for args in "32768 small" "32768" "262144" "1048576"; do
    echo "$ref $(git rev-parse --short=8 $ref): $(cd /tmp && PYTHONPATH=/work/qubes-core-qrexec timeout 60 python3 /work/exc_reply_check.py /tmp/wt $args 2>&1 | tail -1)"
  done
done
git worktree remove --force /tmp/wt; git worktree prune
