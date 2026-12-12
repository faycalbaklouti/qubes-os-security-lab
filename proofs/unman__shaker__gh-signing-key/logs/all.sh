cd /root/e2e/K1b/gh
./run.sh dnf stock > dnf-stock.log 2>&1
./run.sh dnf patched > dnf-patched.log 2>&1
./run.sh state stock > state-stock.log 2>&1
./run.sh state patched > state-patched.log 2>&1
touch all.done
