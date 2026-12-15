cd /root/e2e/K1b/git
./run.sh cleanup
./run.sh setup > setup.log 2>&1
./run.sh apply stock > apply-stock.log 2>&1
./run.sh repos > repos.log 2>&1
{ echo "# $(date -u)"; rpm -q qubes-core-dom0 qubes-core-qrexec; ./run.sh test stock; } > test-stock.log 2>&1
./run.sh apply patched > apply-patched.log 2>&1
./run.sh repos > repos-patched.log 2>&1
{ echo "# $(date -u)"; ./run.sh test patched; } > test-patched.log 2>&1
echo ALLDONE > all.done
