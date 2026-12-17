
set -u
cd /srv/qubes-lab/repos/qubes-core-admin
echo "=== merge 8c29e525 parents"; git log -1 --format='%P%n%B' 8c29e525
echo "=== which commits came via the merge"; git log --format='%h %an | %s' 8c29e525^1..8c29e525^2
echo; for c in 3b2dcc1b e302f3da 5e6c1d25; do echo "=================== $c"; git show --stat --format='%H%nAuthor: %an <%ae>%nDate: %ad%nCommit: %cn %cd%n%n%B' $c; git show --format= $c; done
