cd /srv/qubes-lab/runs/completion-20261212/K1b-e2e-community-kits/work
rm -rf sf/out-44-stock sf/out-44-patched sf/out-41-stock
./sf-build.sh 44 stock > sf-44-stock.log 2>&1
./sf-build.sh 44 patched > sf-44-patched.log 2>&1
./sf-build.sh 41 stock > sf-41-stock.log 2>&1
touch sf-all.done
