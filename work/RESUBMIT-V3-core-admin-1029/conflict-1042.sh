set -e
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/holdfix-move-1042
mkdir -p $W/scratch; cd $W/scratch
rm -rf repo; git clone -q --no-checkout /srv/qubes-lab/repos/qubes-core-admin repo 2>&1 | tail -2; cd repo
git fetch -q /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben-threads-2/pr-move/qubes-core-admin-netvm-detach-on-set.bundle netvm-detach-on-set:move 2>&1 || git bundle list-heads /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben-threads-2/pr-move/qubes-core-admin-netvm-detach-on-set.bundle
git rev-parse move
git cat-file -e fb2b66d8a11b8d11ded97decce978ce9b18c6f28 && echo base-present
git checkout -q -b pr1042 fb2b66d8a11b8d11ded97decce978ce9b18c6f28
git -c user.name=x -c user.email=x@x apply --3way /srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/QubesOS__qubes-core-admin__1042.diff && git -c user.name=x -c user.email=x@x commit -qam pr1042 && echo applied-1042
git diff --stat fb2b66d8a11b8d11ded97decce978ce9b18c6f28 pr1042
git merge-tree --write-tree --name-only move pr1042; echo merge-tree-rc=$?
