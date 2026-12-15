
set -eu
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin
export GIT_AUTHOR_NAME=arms GIT_AUTHOR_EMAIL=arms@localhost GIT_COMMITTER_NAME=arms GIT_COMMITTER_EMAIL=arms@localhost
idx=$(mktemp)
GIT_INDEX_FILE=$idx git read-tree rcca/1029
entry=$(git ls-tree origin/main -- qubes/app.py)
GIT_INDEX_FILE=$idx git update-index --add --cacheinfo "$(echo "$entry" | awk '{print $1}'),$(echo "$entry" | awk '{print $3}'),qubes/app.py"
tree=$(GIT_INDEX_FILE=$idx git write-tree); rm -f $idx
git commit-tree $tree -p rcca/1029 -m "arm4: head with qubes/app.py reverted (no pre-pass)"
